import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/cache/offline_cache.dart';
import '../../../domain/entities/transaction.dart';
import '../../../domain/usecases/delete_transaction_usecase.dart';
import '../../../domain/usecases/get_transactions_usecase.dart';
import 'transactions_state.dart';

/// Owns the transaction rows for a single ledger (the ledger table body).
/// Each ledger's rows are cached in [OfflineCache] so the table still renders
/// without a connection while [load] refreshes it.
class TransactionsCubit extends Cubit<TransactionsState> {
  TransactionsCubit(this._get, this._delete, this._cache) : super(const TransactionsState());

  final GetTransactionsUseCase _get;
  final DeleteTransactionUseCase _delete;
  final OfflineCache _cache;

  int? _ledgerId;

  Future<void> load(int ledgerId) async {
    // A refresh of the same ledger keeps its rows on screen; switching ledgers
    // must not show the previous one's rows while the new ones load.
    final isRefresh = _ledgerId == ledgerId;
    _ledgerId = ledgerId;
    final key = OfflineCacheKeys.ledgerTransactions(ledgerId);
    final cached = _cache.readList(key, 'transactions').map(Transaction.fromJson).toList();
    final cachedOpening = (_cache.read(key)?['opening'] as num?)?.toInt() ?? 0;
    final keepShown = cached.isEmpty && isRefresh;
    emit(TransactionsState(
      status: TransactionsStatus.loading,
      transactions: keepShown ? state.transactions : cached,
      openingMinor: keepShown ? state.openingMinor : cachedOpening,
    ));

    final res = await _get(ledgerId);
    await res.fold(
      (f) async => emit(state.copyWith(
        // Keep the cached rows visible; only surface a failure with nothing to show.
        status: state.transactions.isEmpty
            ? TransactionsStatus.failure
            : TransactionsStatus.success,
        errorKey: f.message,
      )),
      (entries) async {
        emit(state.copyWith(
          status: TransactionsStatus.success,
          transactions: entries.transactions,
          openingMinor: entries.openingMinor,
          clearError: true,
        ));
        await _cache.write(key, {
          'transactions': entries.transactions.map((t) => t.toJson()).toList(),
          'opening': entries.openingMinor,
        });
      },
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
