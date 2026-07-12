import 'package:get_it/get_it.dart';

import '/core/network/api_client.dart';
import '/features/auth/presentation/bloc/auth/auth_cubit.dart';
import '/logic/storage/key_value_storage.dart';
import '../data/datasources/settings_remote_datasource.dart';
import '../data/repositories/settings_repository_impl.dart';
import '../domain/repositories/settings_repository.dart';
import '../domain/usecases/update_default_currency_usecase.dart';
import '../presentation/bloc/settings/settings_cubit.dart';

Future<void> injectSettingsSingletons(GetIt sl) async {
  // Data layer
  sl.registerLazySingleton<SettingsRemoteDataSource>(
    () => SettingsRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(sl<SettingsRemoteDataSource>()),
  );

  // Use cases
  sl.registerLazySingleton<UpdateDefaultCurrencyUseCase>(
    () => UpdateDefaultCurrencyUseCase(sl<SettingsRepository>()),
  );
}

/// Page-scoped cubit — a fresh instance each time Settings opens.
Future<void> injectSettingsFactories(GetIt sl) async {
  sl.registerFactory<SettingsCubit>(
    () => SettingsCubit(
      sl<UpdateDefaultCurrencyUseCase>(),
      sl<KeyValueStorage>(),
      sl<AuthCubit>(),
    ),
  );
}
