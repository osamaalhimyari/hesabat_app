import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/UseCase/usecase.dart';
import '../../domain/usecases/get_overview_usecase.dart';
import 'dashboard_state.dart';

/// Owns the Home dashboard overview (cash wallet + to-pay/to-receive circles).
class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._getOverview) : super(const DashboardState());

  final GetOverviewUseCase _getOverview;

  Future<void> load() async {
    emit(state.copyWith(status: DashboardStatus.loading, clearError: true));
    final res = await _getOverview(const NoParams());
    res.fold(
      (f) => emit(state.copyWith(status: DashboardStatus.failure, errorKey: f.message)),
      (o) => emit(state.copyWith(status: DashboardStatus.success, overview: o, clearError: true)),
    );
  }

  Future<void> refresh() => load();
}
