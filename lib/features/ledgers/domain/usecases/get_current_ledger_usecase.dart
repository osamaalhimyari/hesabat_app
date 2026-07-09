import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/ledger.dart';
import '../repositories/ledgers_repository.dart';

class GetCurrentLedgerUseCase extends UseCase<Ledger, int> {
  GetCurrentLedgerUseCase(this._repository);
  final LedgersRepository _repository;

  @override
  Future<Either<Failure, Ledger>> call(int contactId) => _repository.getCurrent(contactId);
}
