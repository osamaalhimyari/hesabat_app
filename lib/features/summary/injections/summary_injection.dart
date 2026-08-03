import 'package:get_it/get_it.dart';

import '/core/cache/offline_cache.dart';
import '/core/network/api_client.dart';
import '../data/datasources/summary_remote_datasource.dart';
import '../data/repositories/summary_repository_impl.dart';
import '../domain/repositories/summary_repository.dart';
import '../domain/usecases/get_contact_summary_usecase.dart';
import '../presentation/bloc/summary_cubit.dart';

Future<void> injectSummarySingletons(GetIt sl) async {
  sl.registerLazySingleton<SummaryRemoteDataSource>(
    () => SummaryRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<SummaryRepository>(
    () => SummaryRepositoryImpl(sl<SummaryRemoteDataSource>()),
  );
  sl.registerLazySingleton<GetContactSummaryUseCase>(
    () => GetContactSummaryUseCase(sl<SummaryRepository>()),
  );
}

Future<void> injectSummaryFactories(GetIt sl) async {
  sl.registerFactory<SummaryCubit>(
    () => SummaryCubit(sl<GetContactSummaryUseCase>(), sl<OfflineCache>()),
  );
}
