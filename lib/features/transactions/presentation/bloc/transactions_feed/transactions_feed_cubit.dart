import 'package:hydrated_bloc/hydrated_bloc.dart';

import '/core/cache/cache_scope.dart';
import '/core/UseCase/usecase.dart';
import '../../../domain/entities/transaction.dart';
import '../../../domain/usecases/get_feed_usecase.dart';
import 'transactions_feed_state.dart';

/// Owns the global transactions feed (all contacts + personal, newest first).
/// Persisted via [HydratedCubit] so the feed shows instantly on launch/offline
/// while [load] refreshes it.
class TransactionsFeedCubit extends HydratedCubit<TransactionsFeedState> {
  TransactionsFeedCubit(this._getFeed) : super(const TransactionsFeedState());

  final GetFeedUseCase _getFeed;

  Future<void> load() async {
    emit(state.copyWith(status: FeedStatus.loading, clearError: true));
    final res = await _getFeed(const NoParams());
    res.fold(
      (f) => emit(state.copyWith(status: FeedStatus.failure, errorKey: f.message)),
      (list) => emit(state.copyWith(
        status: FeedStatus.success,
        transactions: list,
        clearError: true,
      )),
    );
  }

  Future<void> refresh() => load();

  @override
  TransactionsFeedState? fromJson(Map<String, dynamic> json) {
    if (!CacheScope.ownedByCurrentUser(json)) return null;
    final list = json['transactions'];
    if (list is! List) return null;
    return TransactionsFeedState(
      status: FeedStatus.success,
      transactions: list
          .whereType<Map>()
          .map((m) => Transaction.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }

  @override
  Map<String, dynamic>? toJson(TransactionsFeedState state) {
    if (state.status != FeedStatus.success) return null;
    return CacheScope.stamp({'transactions': state.transactions.map((t) => t.toJson()).toList()});
  }
}
