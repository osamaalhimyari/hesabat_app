import 'package:get_it/get_it.dart';

import '/core/cache/offline_cache.dart';
import '/core/network/api_client.dart';
import '../data/datasources/transactions_remote_datasource.dart';
import '../data/repositories/transactions_repository_impl.dart';
import '../domain/repositories/transactions_repository.dart';
import '../domain/usecases/delete_transaction_usecase.dart';
import '../domain/usecases/get_feed_usecase.dart';
import '../domain/usecases/get_transactions_usecase.dart';
import '../domain/usecases/save_transaction_usecase.dart';
import '../presentation/bloc/transaction_form/transaction_form_cubit.dart';
import '../presentation/bloc/transactions/transactions_cubit.dart';
import '../presentation/bloc/transactions_feed/transactions_feed_cubit.dart';

Future<void> injectTransactionsSingletons(GetIt sl) async {
  sl.registerLazySingleton<TransactionsRemoteDataSource>(
    () => TransactionsRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<TransactionsRepository>(
    () => TransactionsRepositoryImpl(sl<TransactionsRemoteDataSource>()),
  );

  sl.registerLazySingleton<GetTransactionsUseCase>(() => GetTransactionsUseCase(sl<TransactionsRepository>()));
  sl.registerLazySingleton<GetFeedUseCase>(() => GetFeedUseCase(sl<TransactionsRepository>()));
  sl.registerLazySingleton<SaveTransactionUseCase>(
    () => SaveTransactionUseCase(sl<TransactionsRepository>()),
  );
  sl.registerLazySingleton<DeleteTransactionUseCase>(() => DeleteTransactionUseCase(sl<TransactionsRepository>()));
}

Future<void> injectTransactionsFactories(GetIt sl) async {
  sl.registerFactory<TransactionsCubit>(
    () => TransactionsCubit(
      sl<GetTransactionsUseCase>(),
      sl<DeleteTransactionUseCase>(),
      sl<OfflineCache>(),
    ),
  );
  sl.registerFactory<TransactionsFeedCubit>(
    () => TransactionsFeedCubit(sl<GetFeedUseCase>(), sl<DeleteTransactionUseCase>()),
  );
  sl.registerFactory<TransactionFormCubit>(
    () => TransactionFormCubit(sl<SaveTransactionUseCase>()),
  );
}
