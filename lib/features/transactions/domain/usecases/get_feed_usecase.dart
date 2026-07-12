import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/transaction.dart';
import '../repositories/transactions_repository.dart';

/// The global feed: every transaction (personal + debt), newest first.
class GetFeedUseCase extends UseCase<List<Transaction>, NoParams> {
  GetFeedUseCase(this._repository);
  final TransactionsRepository _repository;

  @override
  Future<Either<Failure, List<Transaction>>> call(NoParams params) =>
      _repository.getFeed();
}
