import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the bearer access token in the platform keystore (iOS Keychain /
/// Android Keystore). Never use SharedPreferences for tokens. A small in-memory
/// cache lets the Dio interceptor attach the token synchronously after the
/// first read on launch.
class TokenStorage {
  TokenStorage(this._secure);

  final FlutterSecureStorage _secure;
  static const _key = 'access_token';

  String? _cached;

  /// Cached token (null until [read] runs once, e.g. during auth bootstrap).
  String? get cached => _cached;

  Future<String?> read() async {
    _cached ??= await _secure.read(key: _key);
    return _cached;
  }

  Future<void> save(String token) async {
    _cached = token;
    await _secure.write(key: _key, value: token);
  }

  Future<void> clear() async {
    _cached = null;
    await _secure.delete(key: _key);
  }
}
