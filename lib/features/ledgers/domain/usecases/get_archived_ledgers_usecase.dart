import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/ledger.dart';
import '../repositories/ledgers_repository.dart';

class GetArchivedLedgersUseCase extends UseCase<List<Ledger>, int> {
  GetArchivedLedgersUseCase(this._repository);
  final LedgersRepository _repository;

  @override
  Future<Either<Failure, List<Ledger>>> call(int contactId) => _repository.getArchived(contactId);
}
