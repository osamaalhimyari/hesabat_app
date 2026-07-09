import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/transaction.dart';
import '../repositories/transactions_repository.dart';

class GetTransactionsUseCase extends UseCase<List<Transaction>, int> {
  GetTransactionsUseCase(this._repository);
  final TransactionsRepository _repository;

  @override
  Future<Either<Failure, List<Transaction>>> call(int ledgerId) =>
      _repository.getByLedger(ledgerId);
}
