import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/ledger.dart';
import '../repositories/ledgers_repository.dart';

class GetCurrentLedgerParams {
  const GetCurrentLedgerParams(this.contactId, {this.currency});
  final int contactId;

  /// Which currency's active ledger to load; null → the contact's default one.
  final String? currency;
}

class GetCurrentLedgerUseCase extends UseCase<Ledger, GetCurrentLedgerParams> {
  GetCurrentLedgerUseCase(this._repository);
  final LedgersRepository _repository;

  @override
  Future<Either<Failure, Ledger>> call(GetCurrentLedgerParams params) =>
      _repository.getCurrent(params.contactId, currency: params.currency);
}
