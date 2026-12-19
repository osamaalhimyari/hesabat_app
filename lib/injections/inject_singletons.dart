import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '/core/cache/offline_cache.dart';
import '/core/network/api_client.dart';
import '/core/network/dio_api_client.dart';
import '/core/services/locale_service.dart';
import '/core/services/theme_service.dart';
import '/features/auth/injections/auth_injection.dart';
import '/features/categories/injections/categories_injection.dart';
import '/features/contacts/injections/contacts_injection.dart';
import '/features/dashboard/injections/dashboard_injection.dart';
import '/features/ledgers/injections/ledgers_injection.dart';
import '/features/settings/injections/settings_injection.dart';
import '/features/statements/injections/statements_injection.dart';
import '/features/summary/injections/summary_injection.dart';
import '/features/transactions/injections/transactions_injection.dart';
import '/logic/auth/session_signal.dart';
import '/logic/auth/token_storage.dart';
import '/logic/localization/locale_cubit.dart';
import '/logic/storage/key_value_storage.dart';
import '/logic/storage/shared_prefs_storage.dart';
import '/logic/theme/theme_cubit.dart';

/// Long-lived singletons. Order matters: storage + session signal come up
/// before the network layer and the auth cubit that depend on them.
Future<void> injectSingletons(GetIt sl) async {
  // ===== Locale + theme (HydratedCubits; storage set up in main) =====
  final localeCubit = LocaleCubit();
  sl.registerSingleton<LocaleCubit>(localeCubit);
  sl.registerSingleton<LocaleService>(localeCubit);

  final themeCubit = ThemeCubit();
  sl.registerSingleton<ThemeCubit>(themeCubit);
  sl.registerSingleton<ThemeService>(themeCubit);

  // ===== Storage =====
  final prefs = await SharedPreferences.getInstance();
  sl.registerLazySingleton<KeyValueStorage>(() => SharedPrefsStorage(prefs));
  sl.registerLazySingleton<OfflineCache>(() => OfflineCache(sl<KeyValueStorage>()));
  sl.registerLazySingleton<TokenStorage>(() => TokenStorage(const FlutterSecureStorage()));
  sl.registerSingleton<SessionSignal>(SessionSignal());

  // ===== Network =====
  sl.registerLazySingleton<ApiClient>(
    () => DioApiClient(sl<TokenStorage>(), sl<SessionSignal>()),
  );

  // ===== Feature singletons =====
  await injectAuthSingletons(sl);
  await injectCategoriesSingletons(sl);
  await injectContactsSingletons(sl);
  await injectLedgersSingletons(sl);
  await injectTransactionsSingletons(sl);
  await injectSummarySingletons(sl);
  await injectDashboardSingletons(sl);
  await injectSettingsSingletons(sl);
  await injectStatementsSingletons(sl);
}
