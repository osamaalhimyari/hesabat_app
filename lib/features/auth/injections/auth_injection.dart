import 'package:get_it/get_it.dart';

import '/core/cache/offline_cache.dart';
import '/core/network/api_client.dart';
import '/logic/auth/session_signal.dart';
import '/logic/auth/token_storage.dart';
import '../data/datasources/auth_remote_datasource.dart';
import '../data/repositories/auth_repository_impl.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/usecases/get_me_usecase.dart';
import '../domain/usecases/login_usecase.dart';
import '../domain/usecases/logout_usecase.dart';
import '../domain/usecases/register_usecase.dart';
import '../presentation/bloc/auth/auth_cubit.dart';

Future<void> injectAuthSingletons(GetIt sl) async {
  // Data layer
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(sl<AuthRemoteDataSource>(), sl<TokenStorage>()),
  );

  // Use cases
  sl.registerLazySingleton<LoginUseCase>(() => LoginUseCase(sl<AuthRepository>()));
  sl.registerLazySingleton<RegisterUseCase>(() => RegisterUseCase(sl<AuthRepository>()));
  sl.registerLazySingleton<GetMeUseCase>(() => GetMeUseCase(sl<AuthRepository>()));
  sl.registerLazySingleton<LogoutUseCase>(() => LogoutUseCase(sl<AuthRepository>()));

  // App-lifetime cubit (drives the router redirect).
  sl.registerSingleton<AuthCubit>(
    AuthCubit(
      sl<LoginUseCase>(),
      sl<RegisterUseCase>(),
      sl<GetMeUseCase>(),
      sl<LogoutUseCase>(),
      sl<TokenStorage>(),
      sl<SessionSignal>(),
      sl<OfflineCache>(),
    ),
  );
}
