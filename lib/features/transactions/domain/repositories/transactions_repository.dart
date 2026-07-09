import 'package:dartz/dartz.dart';

import '/core/errors/failures.dart';
import '../entities/transaction.dart';
import '../entities/transaction_type.dart';

abstract class TransactionsRepository {
  Future<Either<Failure, List<Transaction>>> getByLedger(int ledgerId);

  Future<Either<Failure, Transaction>> create({
    required int ledgerId,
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
