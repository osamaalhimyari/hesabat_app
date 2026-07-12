import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/category.dart';
import '../repositories/categories_repository.dart';

class CreateCategoryUseCase extends UseCase<Category, String> {
  CreateCategoryUseCase(this._repository);
  final CategoriesRepository _repository;

  @override
  Future<Either<Failure, Category>> call(String name) => _repository.create(name);
}
