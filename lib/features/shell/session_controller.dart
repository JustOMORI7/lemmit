import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/storage/preferences_store.dart';
import '../../core/storage/secure_token_store.dart';
import '../../core/utils/instance_url.dart';
import '../../data/models/site.dart';
import '../../data/repositories/lemmy_repository.dart';

/// Owns instance configuration, the authenticated session and secure token
/// persistence. No password is ever stored.
class SessionController extends ChangeNotifier {
  SessionController({
    required LemmyRepository repository,
    required ApiClient apiClient,
    required PreferencesStore preferences,
    required SecureTokenStore tokenStore,
  })  : _repository = repository,
        _api = apiClient,
        _preferences = preferences,
        _tokenStore = tokenStore {
    _api.onUnauthorized = _handleUnauthorized;
  }

  final LemmyRepository _repository;
  final ApiClient _api;
  final PreferencesStore _preferences;
  final SecureTokenStore _tokenStore;

  bool _initializing = true;
  bool _onboardingComplete = false;
  String? _instanceUrl;
  String? _startupError;
  String? _profileError;
  SiteInfo? _site;
  MyUser? _myUser;
  String? _token;
  UnreadCount _unread = const UnreadCount();
  bool _sessionExpired = false;

  bool get isInitializing => _initializing;
  bool get onboardingComplete => _onboardingComplete;
  String? get instanceUrl => _instanceUrl;
  String get instanceHost =>
      _instanceUrl == null ? '' : InstanceUrl.hostOf(_instanceUrl!);
  String? get startupError => _startupError;
  String? get profileError => _profileError;
  SiteInfo? get site => _site;
  MyUser? get myUser => _myUser;
  bool get isAuthenticated => _token != null;
  UnreadCount get unread => _unread;
  bool get sessionExpired => _sessionExpired;

  bool get hasInstance => _instanceUrl != null;

  Future<void> bootstrap() async {
    _initializing = true;
    notifyListeners();

    String? token;
    try {
      final instance = await _preferences.readInstanceUrl();
      _onboardingComplete = await _preferences.readOnboardingComplete();
      token = await _tokenStore.readToken();

      if (instance != null && instance.isNotEmpty) {
        final normalized = InstanceUrl.tryNormalize(instance) ?? instance;
        _instanceUrl = normalized;
        _api.configure(normalized);
        if (token != null && token.isNotEmpty) {
          _token = token;
          _api.setToken(token);
        }
        try {
          final response = await _repository.getSite();
          _site = response.site;
          _myUser = response.myUser;
          if (_token != null && _myUser == null) {
            // A token was stored but the instance no longer recognises it.
            await _discardToken();
          }
          _startupError = null;
        } on ApiException catch (error) {
          _startupError = error.message;
        }
      } else {
        _onboardingComplete = false;
      }
    } on Object catch (error) {
      _startupError = ApiException.friendly(error);
    }

    _initializing = false;
    notifyListeners();

    if (token != null && _token != null) {
      unawaited(refreshUnreadCounts());
    }
  }

  /// Connects to an instance without changing the onboarding flag. The user
  /// can then browse anonymously or sign in.
  Future<SiteInfo> connectToInstance(String input) async {
    final normalized = InstanceUrl.normalize(input);
    final changed = _instanceUrl != null && _instanceUrl != normalized;
    final previousInstance = _instanceUrl;
    final previousSite = _site;
    final previousUser = _myUser;
    final previousToken = _token;

    if (changed) {
      await _discardToken();
      _site = null;
      _myUser = null;
    }

    _api.configure(normalized);
    try {
      final response = await _repository.getSite();
      _instanceUrl = normalized;
      _site = response.site;
      _myUser = response.myUser ?? _myUser;
      _startupError = null;
      _profileError = null;
      await _preferences.writeInstanceUrl(normalized);
      if (changed) {
        await _tokenStore.clearToken();
      }
      notifyListeners();
      return response.site;
    } on Object {
      // Restore the previous working configuration if the new instance failed.
      if (previousInstance != null) {
        _api.configure(previousInstance);
      }
      _instanceUrl = previousInstance;
      _site = previousSite;
      _myUser = previousUser;
      if (changed && previousToken != null) {
        _token = previousToken;
        _api.setToken(previousToken);
        await _tokenStore.writeToken(previousToken);
      }
      notifyListeners();
      rethrow;
    }
  }

  Future<void> completeOnboarding() async {
    _onboardingComplete = true;
    await _preferences.writeOnboardingComplete(true);
    notifyListeners();
  }

  Future<void> signIn({
    required String usernameOrEmail,
    required String password,
    String? totpToken,
  }) async {
    final response = await _repository.login(
      usernameOrEmail: usernameOrEmail,
      password: password,
      totpToken: totpToken,
    );
    if (response.jwt.isEmpty) {
      throw const ApiException('The instance did not return a session token.');
    }

    _token = response.jwt;
    _api.setToken(response.jwt);
    await _tokenStore.writeToken(response.jwt);
    _sessionExpired = false;
    _profileError = null;

    try {
      final siteResponse = await _repository.getSite();
      _site = siteResponse.site;
      _myUser = siteResponse.myUser;
      if (_myUser == null) {
        await _discardToken();
        throw const ApiException(
          'The instance did not accept the new session. Try signing in again.',
          isUnauthorized: true,
        );
      }
      try {
        _unread = await _repository.getUnreadCount();
      } on Object {
        _unread = const UnreadCount();
      }
    } on ApiException catch (error) {
      if (error.isUnauthorized) {
        notifyListeners();
        rethrow;
      }
      // The login succeeded, but loading the profile failed. Keep the token
      // and let the profile screen retry instead of discarding the session.
      _profileError = error.message;
    }

    notifyListeners();
  }

  Future<void> refreshProfile() async {
    if (_token == null || _instanceUrl == null) return;
    _profileError = null;
    try {
      final response = await _repository.getSite();
      _site = response.site;
      _myUser = response.myUser;
      if (_myUser == null) {
        await _discardToken();
      }
      notifyListeners();
    } on ApiException catch (error) {
      _profileError = error.message;
      notifyListeners();
    }
  }

  Future<void> refreshUnreadCounts() async {
    if (!isAuthenticated) return;
    try {
      final unread = await _repository.getUnreadCount();
      _unread = unread;
      notifyListeners();
    } on Object {
      // Badges are non-critical; screens surface actionable API errors.
    }
  }

  Future<void> setPrivateMessagesRead(int count) async {
    if (!isAuthenticated || count <= 0) return;
    final remaining = (_unread.privateMessages - count).clamp(0, 1 << 30);
    _unread = UnreadCount(
      replies: _unread.replies,
      mentions: _unread.mentions,
      privateMessages: remaining,
    );
    notifyListeners();
  }

  Future<void> logout() async {
    await _discardToken();
    _profileError = null;
    _sessionExpired = false;
    notifyListeners();
  }

  /// Changes the active instance and clears the previous session. Callers
  /// should warn the user before invoking this.
  Future<SiteInfo> switchInstance(String input) async {
    final normalized = InstanceUrl.normalize(input);
    if (normalized == _instanceUrl) {
      return _site ?? await connectToInstance(input);
    }
    await logout();
    final site = await connectToInstance(normalized);
    return site;
  }

  bool consumeSessionExpired() {
    if (!_sessionExpired) return false;
    _sessionExpired = false;
    return true;
  }

  Future<void> _discardToken() async {
    _token = null;
    _api.setToken(null);
    _myUser = null;
    _unread = const UnreadCount();
    await _tokenStore.clearToken();
  }

  void _handleUnauthorized() {
    if (_token == null) return;
    _token = null;
    _myUser = null;
    _unread = const UnreadCount();
    _sessionExpired = true;
    unawaited(_tokenStore.clearToken());
    notifyListeners();
  }

  @override
  void dispose() {
    _api.onUnauthorized = null;
    super.dispose();
  }
}
