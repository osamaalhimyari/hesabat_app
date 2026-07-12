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
    if (_cached != null) return _cached;
    try {
      _cached = await _secure.read(key: _key);
    } catch (_) {
      // A token written by a previous install can fail to decrypt after the
      // Android Keystore key is rotated (common on reinstall/rebuild). Treat it
      // as "no token" and drop the corrupt entry so the app falls back to login
      // instead of hanging on the splash screen.
      _cached = null;
      await _safeDelete();
    }
    return _cached;
  }

  Future<void> save(String token) async {
    _cached = token;
    await _secure.write(key: _key, value: token);
  }

  Future<void> clear() async {
    _cached = null;
    await _safeDelete();
  }

  Future<void> _safeDelete() async {
    try {
      await _secure.delete(key: _key);
    } catch (_) {
      // Best effort — a failed delete must never block the auth flow.
    }
  }
}
