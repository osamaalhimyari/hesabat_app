import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/get_contact_summary_usecase.dart';
import 'summary_state.dart';

class SummaryCubit extends Cubit<SummaryState> {
  SummaryCubit(this._get) : super(const SummaryState());

  final GetContactSummaryUseCase _get;
  int? _contactId;

  Future<void> load(int contactId) async {
    _contactId = contactId;
    emit(state.copyWith(status: SummaryStatus.loading, clearError: true));
    final res = await _get(contactId);
    res.fold(
      (f) => emit(state.copyWith(status: SummaryStatus.failure, errorKey: f.message)),
      (list) => emit(state.copyWith(status: SummaryStatus.success, summaries: list, clearError: true)),
    );
  }

  Future<void> refresh() async {
    if (_contactId != null) await load(_contactId!);
  }
}
