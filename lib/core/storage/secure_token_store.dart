import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Session tokens are kept in the Android Keystore-backed secure storage.
/// Passwords are never persisted.
class SecureTokenStore {
  const SecureTokenStore();

  static const _tokenKey = 'lemmy_session_jwt';

  FlutterSecureStorage get _storage => const FlutterSecureStorage();

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<void> writeToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<void> clearToken() => _storage.delete(key: _tokenKey);
}
