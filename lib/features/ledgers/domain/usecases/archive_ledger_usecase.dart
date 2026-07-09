import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/ledger.dart';
import '../repositories/ledgers_repository.dart';

class ArchiveLedgerUseCase extends UseCase<Ledger, int> {
  ArchiveLedgerUseCase(this._repository);
  final LedgersRepository _repository;

  @override
  Future<Either<Failure, Ledger>> call(int ledgerId) => _repository.archive(ledgerId);
}
