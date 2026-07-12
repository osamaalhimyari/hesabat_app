import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/UseCase/usecase.dart';
import '../../../domain/usecases/get_feed_usecase.dart';
import 'transactions_feed_state.dart';

/// Owns the global transactions feed (all contacts + personal, newest first).
class TransactionsFeedCubit extends Cubit<TransactionsFeedState> {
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
}
