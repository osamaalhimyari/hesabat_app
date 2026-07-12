import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../repositories/categories_repository.dart';

class DeleteCategoryUseCase extends UseCase<Unit, int> {
  DeleteCategoryUseCase(this._repository);
  final CategoriesRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(int id) => _repository.delete(id);
}
