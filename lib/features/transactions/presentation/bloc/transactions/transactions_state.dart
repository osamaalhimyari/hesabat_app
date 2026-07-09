import 'package:equatable/equatable.dart';

import '../../../domain/entities/transaction.dart';

enum TransactionsStatus { initial, loading, success, failure }

class TransactionsState extends Equatable {
  const TransactionsState({
    this.status = TransactionsStatus.initial,
    this.transactions = const [],
    this.errorKey,
  });

  final TransactionsStatus status;
  final List<Transaction> transactions;
  final String? errorKey;

  bool get isLoading => status == TransactionsStatus.loading;

  TransactionsState copyWith({
    TransactionsStatus? status,
    List<Transaction>? transactions,
    String? errorKey,
    bool clearError = false,
  }) {
    return TransactionsState(
      status: status ?? this.status,
      transactions: transactions ?? this.transactions,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
    );
  }

  @override
  List<Object?> get props => [status, transactions, errorKey];
}
