import 'package:dartz/dartz.dart';

import '/core/errors/failures.dart';
import '../entities/ledger.dart';

abstract class LedgersRepository {
  Future<Either<Failure, Ledger>> getCurrent(int contactId, {String? currency});
  Future<Either<Failure, List<Ledger>>> getArchived(int contactId);
  Future<Either<Failure, Ledger>> startNew(int contactId);
  Future<Either<Failure, Ledger>> archive(int ledgerId);
  Future<Either<Failure, Ledger>> reopen(int ledgerId);
}
