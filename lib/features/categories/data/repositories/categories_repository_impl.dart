import 'package:dartz/dartz.dart';

import '/core/errors/exceptions.dart';
import '/core/errors/failures.dart';
import '/core/localization/translation_keys.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/categories_repository.dart';
import '../datasources/categories_remote_datasource.dart';

class CategoriesRepositoryImpl implements CategoriesRepository {
  CategoriesRepositoryImpl(this._remote);
  final CategoriesRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<Category>>> getAll() => _guard(() => _remote.fetchAll());

  @override
  Future<Either<Failure, Category>> create(String name) => _guard(() => _remote.create(name));

  @override
  Future<Either<Failure, Unit>> delete(int id) => _guard(() async {
        await _remote.delete(id);
        return unit;
      });

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } on ServerException catch (e) {
      return Left(_map(e));
    } catch (_) {
      return const Left(UnknownFailure(TranslationKeys.errorUnknown));
    }
  }

  Failure _map(ServerException e) {
    if (e.statusCode == 401) return const UnauthorizedFailure(TranslationKeys.unauthorized);
    if (e.statusCode == 404) return const NotFoundFailure(TranslationKeys.errorNotFound);
    // Duplicate name → 409 with `category_exists`.
    if (e.statusCode == 409 || e.serverMessage == 'category_exists') {
      return const ValidationFailure(TranslationKeys.categoryExists);
    }
    if (e.statusCode == 422) return const ValidationFailure(TranslationKeys.validationFailed);
    return ServerFailure(e.message);
  }
}
