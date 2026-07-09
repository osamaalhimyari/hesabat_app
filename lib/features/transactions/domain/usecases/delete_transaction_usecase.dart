import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../repositories/transactions_repository.dart';

class DeleteTransactionUseCase extends UseCase<Unit, int> {
  DeleteTransactionUseCase(this._repository);
  final TransactionsRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(int id) => _repository.delete(id);
}
