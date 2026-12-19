import 'dart:convert';

import '/core/statements/statement_scope.dart';
import '/logic/storage/key_value_storage.dart';
import 'cache_scope.dart';

/// A small JSON store for screens whose data is keyed at runtime (per contact,
/// per ledger) and therefore cannot use [HydratedCubit], whose storage key is
/// fixed per type.
///
/// Every payload carries the owner stamp from [CacheScope], so a cached entry
/// is only ever handed back to the user who produced it. Entries survive app
/// restarts and are wiped on sign-out.
class OfflineCache {
  OfflineCache(this._storage);

  final KeyValueStorage _storage;

  /// Namespace for every key written here — also what [clear] sweeps.
  static const _prefix = 'offline_cache.';

  /// The cached payload for [key], or null when absent, unreadable, or owned by
  /// a different user.
  Map<String, dynamic>? read(String key) {
    final raw = _storage.getString('$_prefix$key');
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final json = Map<String, dynamic>.from(decoded);
      return CacheScope.ownedByCurrentUser(json) ? json : null;
    } catch (_) {
      // Corrupt or written by an older schema — treat as a cache miss.
      return null;
    }
  }

  /// Cached list stored under [key] as `{field: [...]}`, or an empty list.
  List<Map<String, dynamic>> readList(String key, String field) {
    final json = read(key);
    final list = json?[field];
    if (list is! List) return const [];
    return list.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
  }

  /// Persist [data] for [key]. No-op while signed out (nothing to stamp with).
  Future<void> write(String key, Map<String, dynamic> data) async {
    if (CacheScope.currentUserId == null) return;
    try {
      await _storage.setString('$_prefix$key', jsonEncode(CacheScope.stamp(data)));
    } catch (_) {
      // Best effort — a cache write must never break the screen that made it.
    }
  }

  /// Drop every cached entry (called on sign-out).
  Future<void> clear() async {
    for (final key in _storage.keys().where((k) => k.startsWith(_prefix)).toList()) {
      await _storage.remove(key);
    }
  }
}

/// Cache keys, centralized so producers and consumers cannot drift apart.
class OfflineCacheKeys {
  OfflineCacheKeys._();

  /// Year-dependent keys carry the selected statement, so looking at an
  /// archived year never overwrites the current year's offline copy.
  static String get _year => StatementScope.I.cacheSuffix;

  static String contactDetail(int contactId, String? currency) =>
      'contact_detail.$contactId.${currency ?? '_default'}';

  static String ledgerTransactions(int ledgerId) => 'ledger_tx.$ledgerId$_year';

  static String contactSummary(int contactId) => 'summary.$contactId$_year';

  static const categories = 'categories';
}
