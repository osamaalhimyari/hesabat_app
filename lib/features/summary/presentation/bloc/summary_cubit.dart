import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/cache/offline_cache.dart';
import '../../domain/entities/currency_summary.dart';
import '../../domain/usecases/get_contact_summary_usecase.dart';
import 'summary_state.dart';

/// Owns the per-contact totals shown in the account header. Cached in
/// [OfflineCache] so the figures survive an offline launch.
class SummaryCubit extends Cubit<SummaryState> {
  SummaryCubit(this._get, this._cache) : super(const SummaryState());

  final GetContactSummaryUseCase _get;
  final OfflineCache _cache;
  int? _contactId;

  Future<void> load(int contactId) async {
    // Same contact → keep the totals on screen through the refresh; a different
    // contact starts clean rather than flashing the previous one's figures.
    final isRefresh = _contactId == contactId;
    _contactId = contactId;
    final cached = _cache
        .readList(OfflineCacheKeys.contactSummary(contactId), 'summaries')
        .map(CurrencySummary.fromJson)
        .toList();
    emit(SummaryState(
      status: SummaryStatus.loading,
      summaries: cached.isEmpty && isRefresh ? state.summaries : cached,
    ));

    final res = await _get(contactId);
    await res.fold(
      (f) async => emit(state.copyWith(
        // Cached totals stay on screen when the refresh cannot reach the server.
        status: state.summaries.isEmpty ? SummaryStatus.failure : SummaryStatus.success,
        errorKey: f.message,
      )),
      (list) async {
        emit(state.copyWith(status: SummaryStatus.success, summaries: list, clearError: true));
        await _cache.write(OfflineCacheKeys.contactSummary(contactId), {
          'summaries': list.map((s) => s.toJson()).toList(),
        });
      },
    );
  }

  Future<void> refresh() async {
    if (_contactId != null) await load(_contactId!);
  }
}
