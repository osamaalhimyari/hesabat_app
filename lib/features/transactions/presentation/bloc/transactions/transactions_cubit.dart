import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/delete_transaction_usecase.dart';
import '../../../domain/usecases/get_transactions_usecase.dart';
import 'transactions_state.dart';

/// Owns the transaction rows for a single ledger (the ledger table body).
class TransactionsCubit extends Cubit<TransactionsState> {
  TransactionsCubit(this._get, this._delete) : super(const TransactionsState());

  final GetTransactionsUseCase _get;
  final DeleteTransactionUseCase _delete;

  int? _ledgerId;

  Future<void> load(int ledgerId) async {
    _ledgerId = ledgerId;
    emit(state.copyWith(status: TransactionsStatus.loading, clearError: true));
    final res = await _get(ledgerId);
    res.fold(
      (f) => emit(state.copyWith(status: TransactionsStatus.failure, errorKey: f.message)),
      (list) => emit(state.copyWith(
        status: TransactionsStatus.success,
        transactions: list,
        clearError: true,
      )),
    );
  }

  Future<void> refresh() async {
    if (_ledgerId != null) await load(_ledgerId!);
  }

  Future<void> deleteTransaction(int id) async {
    final res = await _delete(id);
    await res.fold((_) async {}, (_) async => refresh());
  }
}
