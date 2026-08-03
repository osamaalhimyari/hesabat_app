import 'package:get_it/get_it.dart';

import '/core/cache/offline_cache.dart';
import '/core/network/api_client.dart';
import '../data/datasources/categories_remote_datasource.dart';
import '../data/repositories/categories_repository_impl.dart';
import '../domain/repositories/categories_repository.dart';
import '../domain/usecases/create_category_usecase.dart';
import '../domain/usecases/delete_category_usecase.dart';
import '../domain/usecases/get_categories_usecase.dart';
import '../presentation/bloc/categories_cubit.dart';

Future<void> injectCategoriesSingletons(GetIt sl) async {
  sl.registerLazySingleton<CategoriesRemoteDataSource>(
    () => CategoriesRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<CategoriesRepository>(
    () => CategoriesRepositoryImpl(sl<CategoriesRemoteDataSource>()),
  );
  sl.registerLazySingleton<GetCategoriesUseCase>(
    () => GetCategoriesUseCase(sl<CategoriesRepository>()),
  );
  sl.registerLazySingleton<CreateCategoryUseCase>(
    () => CreateCategoryUseCase(sl<CategoriesRepository>()),
  );
  sl.registerLazySingleton<DeleteCategoryUseCase>(
    () => DeleteCategoryUseCase(sl<CategoriesRepository>()),
  );
}

Future<void> injectCategoriesFactories(GetIt sl) async {
  sl.registerFactory<CategoriesCubit>(
    () => CategoriesCubit(
      sl<GetCategoriesUseCase>(),
      sl<CreateCategoryUseCase>(),
      sl<DeleteCategoryUseCase>(),
      sl<OfflineCache>(),
    ),
  );
}
