import 'package:get_it/get_it.dart';

import '/core/cache/offline_cache.dart';
import '/core/network/api_client.dart';
import '../data/datasources/ledgers_remote_datasource.dart';
import '../data/repositories/ledgers_repository_impl.dart';
import '../domain/repositories/ledgers_repository.dart';
import '../domain/usecases/archive_ledger_usecase.dart';
import '../domain/usecases/get_archived_ledgers_usecase.dart';
import '../domain/usecases/get_current_ledger_usecase.dart';
import '../domain/usecases/start_new_ledger_usecase.dart';
import '../presentation/bloc/contact_detail/contact_detail_cubit.dart';

Future<void> injectLedgersSingletons(GetIt sl) async {
  sl.registerLazySingleton<LedgersRemoteDataSource>(
    () => LedgersRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<LedgersRepository>(
    () => LedgersRepositoryImpl(sl<LedgersRemoteDataSource>()),
  );

  sl.registerLazySingleton<GetCurrentLedgerUseCase>(() => GetCurrentLedgerUseCase(sl<LedgersRepository>()));
  sl.registerLazySingleton<GetArchivedLedgersUseCase>(() => GetArchivedLedgersUseCase(sl<LedgersRepository>()));
  sl.registerLazySingleton<ArchiveLedgerUseCase>(() => ArchiveLedgerUseCase(sl<LedgersRepository>()));
  sl.registerLazySingleton<StartNewLedgerUseCase>(() => StartNewLedgerUseCase(sl<LedgersRepository>()));
}

Future<void> injectLedgersFactories(GetIt sl) async {
  sl.registerFactory<ContactDetailCubit>(
    () => ContactDetailCubit(
      sl<GetCurrentLedgerUseCase>(),
      sl<GetArchivedLedgersUseCase>(),
      sl<ArchiveLedgerUseCase>(),
      sl<StartNewLedgerUseCase>(),
      sl<OfflineCache>(),
    ),
  );
}
