import 'package:get_it/get_it.dart';

import '/core/network/api_client.dart';
import '../data/datasources/dashboard_remote_datasource.dart';
import '../data/repositories/dashboard_repository_impl.dart';
import '../domain/repositories/dashboard_repository.dart';
import '../domain/usecases/get_overview_usecase.dart';
import '../presentation/bloc/dashboard_cubit.dart';

Future<void> injectDashboardSingletons(GetIt sl) async {
  sl.registerLazySingleton<DashboardRemoteDataSource>(
    () => DashboardRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(sl<DashboardRemoteDataSource>()),
  );
  sl.registerLazySingleton<GetOverviewUseCase>(
    () => GetOverviewUseCase(sl<DashboardRepository>()),
  );
}

Future<void> injectDashboardFactories(GetIt sl) async {
  sl.registerFactory<DashboardCubit>(() => DashboardCubit(sl<GetOverviewUseCase>()));
}
