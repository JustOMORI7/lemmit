import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unifiedpush/unifiedpush.dart';
import 'package:workmanager/workmanager.dart';

import '../settings/settings_controller.dart';
import '../../features/shell/session_controller.dart';
import 'notification_keys.dart';
import 'notification_service.dart';
import 'polling.dart';

/// Owns UnifiedPush registration and the background polling schedule.
///
/// Lemmy instances do not send push messages themselves, so UnifiedPush here
/// works in two ways: an optional user-configured gateway can push to the
/// registered endpoint, and every incoming push (or WorkManager run) triggers
/// an unread-count poll that raises local notifications.
class NotificationController extends ChangeNotifier {
  NotificationController({
    required SettingsController settings,
    required SessionController session,
  })  : _settings = settings,
        _session = session;

  static const _instance = 'remmy';
  static const _liveChannel = MethodChannel('remmy/live_notifications');

  final SettingsController _settings;
  final SessionController _session;
  final NotificationService _service = NotificationService.instance;

  String? _endpoint;
  String? _distributor;
  String _status = 'Not registered';
  bool _busy = false;
  bool _initialized = false;
  bool _workmanagerInitialized = false;
  bool? _lastScheduledEnabled;
  int? _lastScheduledMinutes;
  bool? _lastLiveEnabled;
  String? _lastLiveConfigKey;
  Timer? _foregroundTimer;
  AppLifecycleListener? _lifecycle;
  String _lastGateway = '';

  String? get endpoint => _endpoint;
  String? get distributor => _distributor;
  String get status => _status;
  bool get busy => _busy;
  bool get hasEndpoint => _endpoint != null && _endpoint!.isNotEmpty;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _service.init();
    } on Object {
      // Notifications are optional; never block startup.
    }
    try {
      _distributor = await UnifiedPush.getDistributor();
    } on Object {
      _distributor = null;
    }
    final prefs = await SharedPreferences.getInstance();
    _endpoint = prefs.getString(kUnifiedPushEndpointKey);
    _lastGateway = _settings.gatewayUrl;

    try {
      await UnifiedPush.initialize(
        onNewEndpoint: (endpoint, instance) async {
          if (instance != _instance) return;
          _endpoint = endpoint.url;
          _status = endpoint.temporary
              ? 'Registered (temporary endpoint)'
              : 'Registered';
          _distributor = await UnifiedPush.getDistributor().catchError(
            (_) => _distributor,
          );
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(kUnifiedPushEndpointKey, endpoint.url);
          notifyListeners();
          unawaited(_registerWithGateway());
        },
        onRegistrationFailed: (reason, instance) {
          if (instance != _instance) return;
          _status = 'Registration failed (${reason.name})';
          notifyListeners();
        },
        onUnregistered: (instance) {
          if (instance != _instance) return;
          _endpoint = null;
          _status = 'Unregistered';
          notifyListeners();
        },
        onMessage: (message, instance) {
          if (instance != _instance) return;
          unawaited(pollUnreadNow());
        },
      );
    } on Object catch (error) {
      _status = 'UnifiedPush unavailable';
      debugPrint('UnifiedPush init failed: $error');
    }

    _settings.addListener(_onSettingsChanged);
    _session.addListener(_onSessionChanged);
    _lifecycle = AppLifecycleListener(
      onResume: _onAppResumed,
      onPause: _stopForegroundTimer,
      onHide: _stopForegroundTimer,
    );
    if (_settings.unifiedPushEnabled) {
      unawaited(registerUnifiedPush());
    }
    await _syncPolling();
    await _syncLiveService();
    _syncForegroundTimer();
    if (_settings.notificationsEnabled && _session.isAuthenticated) {
      unawaited(pollUnreadNow());
    }
    notifyListeners();
  }

  Future<bool> setNotificationsEnabled(bool value) async {
    var granted = true;
    if (value) {
      granted = await _service.requestPermission();
    }
    await _settings.setNotificationsEnabled(value);
    await _syncPolling();
    _syncForegroundTimer();
    if (value && _session.isAuthenticated) {
      unawaited(pollUnreadNow());
    }
    return granted;
  }

  Future<void> setUnifiedPushEnabled(bool value) async {
    await _settings.setUnifiedPushEnabled(value);
    if (value) {
      await registerUnifiedPush();
    } else {
      await unregisterUnifiedPush();
    }
  }

  Future<void> registerUnifiedPush() async {
    if (_busy) return;
    _busy = true;
    _status = 'Registering…';
    notifyListeners();
    try {
      await UnifiedPush.tryUseCurrentOrDefaultDistributor();
      await UnifiedPush.register(instance: _instance);
      _distributor = await UnifiedPush.getDistributor();
      if (_distributor == null) {
        _status = 'No UnifiedPush distributor found. '
            'Install one (for example ntfy) and try again.';
      }
    } on Object catch (error) {
      _status = 'Registration failed';
      debugPrint('UnifiedPush register failed: $error');
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> unregisterUnifiedPush() async {
    try {
      await UnifiedPush.unregister(_instance);
    } on Object {
      // Already unregistered.
    }
    _endpoint = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(kUnifiedPushEndpointKey);
    _status = 'Unregistered';
    notifyListeners();
  }

  Future<bool> testNotification() async {
    final granted = await _service.requestPermission();
    if (!granted) return false;
    await _service.test();
    return true;
  }

  Future<void> _registerWithGateway() async {
    final gateway = _settings.gatewayUrl.trim();
    final endpoint = _endpoint;
    if (gateway.isEmpty || endpoint == null || endpoint.isEmpty) return;
    try {
      var base = gateway;
      if (base.endsWith('/')) base = base.substring(0, base.length - 1);
      await http
          .post(
            Uri.parse('$base/register'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(<String, Object?>{
              'endpoint': endpoint,
              'instance': _instance,
              if (_session.instanceUrl != null)
                'lemmy_instance': _session.instanceUrl,
            }),
          )
          .timeout(const Duration(seconds: 15));
    } on Object {
      // Gateway registration is best effort; polling still works.
    }
  }

  Future<void> _syncPolling() async {
    final enabled = _settings.notificationsEnabled &&
        _settings.pollMinutes > 0 &&
        _session.isAuthenticated;
    final minutes = _settings.pollMinutes < 15 ? 15 : _settings.pollMinutes;

    if (_lastScheduledEnabled == enabled &&
        (!enabled || _lastScheduledMinutes == minutes)) {
      return;
    }

    if (!_workmanagerInitialized) {
      try {
        await Workmanager().initialize(
          notificationCallbackDispatcher,
        );
        _workmanagerInitialized = true;
      } on Object {
        return;
      }
    }

    try {
      if (!enabled) {
        await Workmanager().cancelByUniqueName(kPollTaskName);
      } else {
        await Workmanager().registerPeriodicTask(
          kPollTaskName,
          kPollTaskName,
          frequency: Duration(minutes: minutes),
          existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
          constraints: Constraints(networkType: NetworkType.connected),
        );
      }
      _lastScheduledEnabled = enabled;
      _lastScheduledMinutes = minutes;
    } on Object catch (error) {
      debugPrint('WorkManager scheduling failed: $error');
    }
  }

  Future<void> _syncLiveService() async {
    final enabled = _settings.notificationsEnabled &&
        _settings.liveNotificationsEnabled &&
        _session.isAuthenticated;
    if (!enabled) {
      if (_lastLiveEnabled == false) return;
      _lastLiveEnabled = false;
      _lastLiveConfigKey = null;
      try {
        await _liveChannel.invokeMethod<void>('stopService');
      } on Object {
        // Ignore on unsupported platforms / test environments.
      }
      return;
    }

    final instanceUrl = _session.instanceUrl;
    if (instanceUrl == null || instanceUrl.isEmpty) return;
    String? token;
    try {
      token = await const FlutterSecureStorage().read(key: kSessionTokenKey);
    } on Object {
      return;
    }
    if (token == null || token.isEmpty) return;

    final intervalSeconds = _settings.liveNotificationIntervalSeconds;
    final configKey =
        '$instanceUrl|$intervalSeconds|${_settings.notifyReplies}|${_settings.notifyMentions}|${_settings.notifyMessages}';
    if (_lastLiveEnabled == true && _lastLiveConfigKey == configKey) {
      return;
    }

    try {
      await _service.requestPermission();
      await _liveChannel.invokeMethod<void>('startService', {
        'instanceUrl': instanceUrl,
        'token': token,
        'intervalSeconds': intervalSeconds,
        'notifyReplies': _settings.notifyReplies,
        'notifyMentions': _settings.notifyMentions,
        'notifyMessages': _settings.notifyMessages,
      });
      _lastLiveEnabled = true;
      _lastLiveConfigKey = configKey;
    } on Object catch (error) {
      debugPrint('Live notification service failed: $error');
    }
  }

  void _syncForegroundTimer() {
    final active = _settings.notificationsEnabled && _session.isAuthenticated;
    if (!active) {
      _stopForegroundTimer();
      return;
    }
    _foregroundTimer ??= Timer.periodic(const Duration(seconds: 60), (_) {
      unawaited(_pollForeground());
    });
  }

  void _stopForegroundTimer() {
    _foregroundTimer?.cancel();
    _foregroundTimer = null;
  }

  void _onAppResumed() {
    _syncForegroundTimer();
    if (_settings.notificationsEnabled && _session.isAuthenticated) {
      unawaited(_pollForeground());
    }
  }

  Future<void> _pollForeground() async {
    if (!_settings.notificationsEnabled || !_session.isAuthenticated) return;
    await pollUnreadNow();
    await _session.refreshUnreadCounts();
  }

  void _onSettingsChanged() {
    unawaited(_syncPolling());
    unawaited(_syncLiveService());
    _syncForegroundTimer();
    if (_settings.gatewayUrl != _lastGateway) {
      _lastGateway = _settings.gatewayUrl;
      unawaited(_registerWithGateway());
    }
    notifyListeners();
  }

  void _onSessionChanged() {
    unawaited(_syncPolling());
    unawaited(_syncLiveService());
    _syncForegroundTimer();
    notifyListeners();
  }

  @override
  void dispose() {
    _stopForegroundTimer();
    _lifecycle?.dispose();
    _settings.removeListener(_onSettingsChanged);
    _session.removeListener(_onSessionChanged);
    super.dispose();
  }
}
