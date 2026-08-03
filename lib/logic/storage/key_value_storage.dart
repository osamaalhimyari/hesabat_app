/// Non-sensitive local key/value storage. Abstract so the rest of the app does
/// not depend on `shared_preferences` directly. (Tokens live in TokenStorage,
/// which uses the secure keystore instead.)
abstract class KeyValueStorage {
  String? getString(String key);
  Future<void> setString(String key, String value);
  bool? getBool(String key);
  Future<void> setBool(String key, bool value);
  Future<void> remove(String key);

  /// Every key currently stored — lets a namespaced cache sweep its own keys.
  Iterable<String> keys();
}
