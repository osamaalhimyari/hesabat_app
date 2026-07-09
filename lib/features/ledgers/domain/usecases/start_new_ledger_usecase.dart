import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/ledger.dart';
import '../repositories/ledgers_repository.dart';

class StartNewLedgerUseCase extends UseCase<Ledger, int> {
  StartNewLedgerUseCase(this._repository);
  final LedgersRepository _repository;

  @override
  Future<Either<Failure, Ledger>> call(int contactId) => _repository.startNew(contactId);
}
