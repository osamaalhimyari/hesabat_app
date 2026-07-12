import 'package:equatable/equatable.dart';

import '../../../domain/entities/transaction.dart';

enum FeedStatus { initial, loading, success, failure }

class TransactionsFeedState extends Equatable {
  const TransactionsFeedState({
    this.status = FeedStatus.initial,
    this.transactions = const [],
    this.errorKey,
  });

  final FeedStatus status;
  final List<Transaction> transactions;
  final String? errorKey;

  TransactionsFeedState copyWith({
    FeedStatus? status,
    List<Transaction>? transactions,
    String? errorKey,
    bool clearError = false,
  }) {
    return TransactionsFeedState(
      status: status ?? this.status,
      transactions: transactions ?? this.transactions,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
    );
  }

  @override
  List<Object?> get props => [status, transactions, errorKey];
}
