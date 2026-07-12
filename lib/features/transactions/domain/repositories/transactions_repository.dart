import 'package:dartz/dartz.dart';

import '/core/errors/failures.dart';
import '../entities/transaction.dart';
import '../entities/transaction_type.dart';

abstract class TransactionsRepository {
  Future<Either<Failure, List<Transaction>>> getByLedger(int ledgerId);

  /// Every transaction across all contacts + personal, newest first.
  Future<Either<Failure, List<Transaction>>> getFeed({int page});

  Future<Either<Failure, Transaction>> create({
    required int ledgerId,
    required TxType type,
    required String amount,
    required String occurredAt,
    String? note,
  });

  /// Create a personal (contact-less) cash entry — receipt or expense only.
  Future<Either<Failure, Transaction>> createPersonal({
    required TxType type,
    required String amount,
    required String occurredAt,
    String? note,
  });

  Future<Either<Failure, Transaction>> update({
    required int id,
    TxType? type,
    String? amount,
    String? occurredAt,
    String? note,
  });

  Future<Either<Failure, Unit>> delete(int id);
}
