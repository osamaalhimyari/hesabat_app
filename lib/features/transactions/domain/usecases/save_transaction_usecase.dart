import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/transaction.dart';
import '../entities/transaction_type.dart';
import '../repositories/transactions_repository.dart';

/// Add (when [id] is null) or edit (when set) a transaction.
///
/// Routing on create:
///   - [ledgerId] set → debt entry on that ledger (contact-detail context).
///   - otherwise      → a general entry: optional [contactId] links a person
///                      (required by the backend for the four debt types,
///                      informational for receipt/expense). Cash movement is now
///                      derived purely from the type — no flag.
class SaveTransactionParams extends Equatable {
  final int? id;
  final int? ledgerId;
  final int? contactId;
  final TxType type;
  final String amount;
  final String occurredAt;
  final String? note;
  final String? currency;
  final int? categoryId;

  /// On edit, request clearing the category tag (send explicit null).
  final bool clearCategory;

  const SaveTransactionParams({
    this.id,
    this.ledgerId,
    this.contactId,
    required this.type,
    required this.amount,
    required this.occurredAt,
    this.note,
    this.currency,
    this.categoryId,
    this.clearCategory = false,
  });

  @override
  List<Object?> get props =>
      [id, ledgerId, contactId, type, amount, occurredAt, note, currency, categoryId, clearCategory];
}

class SaveTransactionUseCase extends UseCase<Transaction, SaveTransactionParams> {
  SaveTransactionUseCase(this._repository);
  final TransactionsRepository _repository;

  @override
  Future<Either<Failure, Transaction>> call(SaveTransactionParams p) {
    // Edit: type/amount/date/note/currency/category (no contact reshaping).
    if (p.id != null) {
      return _repository.update(
        id: p.id!,
        type: p.type,
        amount: p.amount,
        occurredAt: p.occurredAt,
        note: p.note,
        currency: p.currency,
        categoryId: p.categoryId,
        clearCategory: p.clearCategory,
      );
    }

    // Debt entry on a known ledger (contact-detail context).
    if (p.ledgerId != null) {
      return _repository.create(
        ledgerId: p.ledgerId!,
        type: p.type,
        amount: p.amount,
        occurredAt: p.occurredAt,
        note: p.note,
        currency: p.currency,
        categoryId: p.categoryId,
      );
    }

    // General entry — backend resolves the contact's ledger (if any).
    return _repository.createGeneral(
      type: p.type,
      amount: p.amount,
      occurredAt: p.occurredAt,
      note: p.note,
      currency: p.currency,
      contactId: p.contactId,
      categoryId: p.categoryId,
    );
  }
}
