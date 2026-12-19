import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/ledger_entries.dart';
import '../repositories/transactions_repository.dart';

class GetTransactionsUseCase extends UseCase<LedgerEntries, int> {
  GetTransactionsUseCase(this._repository);
  final TransactionsRepository _repository;

  @override
  Future<Either<Failure, LedgerEntries>> call(int ledgerId) =>
      _repository.getByLedger(ledgerId);
}
