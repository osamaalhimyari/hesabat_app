import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '/features/ledgers/domain/repositories/ledgers_repository.dart';
import '../entities/transaction.dart';
import '../entities/transaction_type.dart';
import '../repositories/transactions_repository.dart';

/// Add (when [id] is null) or edit (when set) a transaction.
///
/// Routing on create:
///   - [ledgerId] set        → debt entry on that ledger (contact-detail context).
///   - [contactId] set       → "settle a person's debt": resolve that contact's
///                             current ledger, then post there.
///   - neither set           → PERSONAL cash entry (receipt/expense).
class SaveTransactionParams extends Equatable {
  final int? id;
  final int? ledgerId;
  final int? contactId;
  final TxType type;
  final String amount;
  final String occurredAt;
  final String? note;

  const SaveTransactionParams({
    this.id,
    this.ledgerId,
    this.contactId,
    required this.type,
    required this.amount,
    required this.occurredAt,
    this.note,
  });

  @override
  List<Object?> get props => [id, ledgerId, contactId, type, amount, occurredAt, note];
}

class SaveTransactionUseCase extends UseCase<Transaction, SaveTransactionParams> {
  SaveTransactionUseCase(this._repository, this._ledgers);
  final TransactionsRepository _repository;
  final LedgersRepository _ledgers;

  @override
  Future<Either<Failure, Transaction>> call(SaveTransactionParams p) async {
    // Edit: type/amount/date/note only (personal↔debt conversion is not allowed).
    if (p.id != null) {
      return _repository.update(
        id: p.id!,
        type: p.type,
        amount: p.amount,
        occurredAt: p.occurredAt,
        note: p.note,
      );
    }

    // Debt entry on a known ledger.
    if (p.ledgerId != null) {
      return _repository.create(
        ledgerId: p.ledgerId!,
        type: p.type,
        amount: p.amount,
        occurredAt: p.occurredAt,
        note: p.note,
      );
    }

    // Settle a chosen person's debt: resolve their current ledger, then post.
    if (p.contactId != null) {
      final ledger = await _ledgers.getCurrent(p.contactId!);
      return ledger.fold(
        Left.new,
        (l) => _repository.create(
          ledgerId: l.id,
          type: p.type,
          amount: p.amount,
          occurredAt: p.occurredAt,
          note: p.note,
        ),
      );
    }

    // Personal cash entry (no contact).
    return _repository.createPersonal(
      type: p.type,
      amount: p.amount,
      occurredAt: p.occurredAt,
      note: p.note,
    );
  }
}
