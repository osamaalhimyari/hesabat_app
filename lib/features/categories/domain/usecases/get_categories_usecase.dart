import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/category.dart';
import '../repositories/categories_repository.dart';

class GetCategoriesUseCase extends UseCase<List<Category>, NoParams> {
  GetCategoriesUseCase(this._repository);
  final CategoriesRepository _repository;

  @override
  Future<Either<Failure, List<Category>>> call(NoParams params) => _repository.getAll();
}
