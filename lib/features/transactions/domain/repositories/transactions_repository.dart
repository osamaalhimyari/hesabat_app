import 'package:dartz/dartz.dart';

import '/core/errors/failures.dart';
import '../entities/ledger_entries.dart';
import '../entities/transaction.dart';
import '../entities/transaction_type.dart';

abstract class TransactionsRepository {
  /// A ledger's rows for the selected year + the balance carried into it.
  Future<Either<Failure, LedgerEntries>> getByLedger(int ledgerId);

  /// Every transaction across all contacts + personal, newest first.
  Future<Either<Failure, List<Transaction>>> getFeed({int page});

  Future<Either<Failure, Transaction>> create({
    required int ledgerId,
    required TxType type,
    required String amount,
    required String occurredAt,
    String? note,
    String? currency,
    int? categoryId,
  });

  /// General "Add entry": optional [contactId] links a person (required for the
  /// four debt types, informational for receipt/expense).
  Future<Either<Failure, Transaction>> createGeneral({
    required TxType type,
    required String amount,
    required String occurredAt,
    String? note,
    String? currency,
    int? contactId,
    int? categoryId,
  });

  Future<Either<Failure, Transaction>> update({
    required int id,
    TxType? type,
    String? amount,
    String? occurredAt,
    String? note,
    String? currency,
    int? categoryId,
    bool clearCategory,
  });

  Future<Either<Failure, Unit>> delete(int id);
}
