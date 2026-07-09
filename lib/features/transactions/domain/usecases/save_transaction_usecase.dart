import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/transaction.dart';
import '../entities/transaction_type.dart';
import '../repositories/transactions_repository.dart';

/// Add (when [id] is null) or edit (when set) a transaction.
class SaveTransactionParams extends Equatable {
  final int? id;
  final int ledgerId;
  final TxType type;
  final String amount;
  final String occurredAt;
  final String? note;

  const SaveTransactionParams({
    this.id,
    required this.ledgerId,
    required this.type,
    required this.amount,
    required this.occurredAt,
    this.note,
  });

  @override
  List<Object?> get props => [id, ledgerId, type, amount, occurredAt, note];
}

class SaveTransactionUseCase extends UseCase<Transaction, SaveTransactionParams> {
  SaveTransactionUseCase(this._repository);
  final TransactionsRepository _repository;

  @override
  Future<Either<Failure, Transaction>> call(SaveTransactionParams p) {
    if (p.id == null) {
      return _repository.create(
        ledgerId: p.ledgerId,
        type: p.type,
        amount: p.amount,
        occurredAt: p.occurredAt,
        note: p.note,
      );
    }
    return _repository.update(
      id: p.id!,
      type: p.type,
      amount: p.amount,
      occurredAt: p.occurredAt,
      note: p.note,
    );
  }
}
