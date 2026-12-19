import 'package:get_it/get_it.dart';

import '/core/network/api_client.dart';
import '/features/auth/presentation/bloc/auth/auth_cubit.dart';
import '/features/auth/presentation/bloc/auth/auth_state.dart';
import '../data/statements_remote_datasource.dart';
import '../data/statements_repository.dart';
import '../presentation/bloc/statements_cubit.dart';

Future<void> injectStatementsSingletons(GetIt sl) async {
  sl.registerLazySingleton<StatementsRemoteDataSource>(
    () => StatementsRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<StatementsRepository>(
    () => StatementsRepository(sl<StatementsRemoteDataSource>()),
  );

  // App-wide: the selected year must survive navigation between pages.
  final cubit = StatementsCubit(sl<StatementsRepository>());
  sl.registerSingleton<StatementsCubit>(cubit);

  // Never carry one account's year selection into another session.
  sl<AuthCubit>().stream.listen((auth) {
    if (auth.status == AuthStatus.unauthenticated) cubit.reset();
  });
}
