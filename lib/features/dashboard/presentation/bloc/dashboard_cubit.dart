import 'package:hydrated_bloc/hydrated_bloc.dart';

import '/core/cache/cache_scope.dart';
import '/core/statements/statement_scope.dart';
import '/core/UseCase/usecase.dart';
import '../../domain/entities/overview.dart';
import '../../domain/usecases/get_overview_usecase.dart';
import 'dashboard_state.dart';

/// Owns the Home dashboard overview (cash wallet + to-pay/to-receive circles).
/// Persisted via [HydratedCubit] so the last-known figures show instantly on
/// launch (and offline) while a fresh [load] refreshes in the background.
class DashboardCubit extends HydratedCubit<DashboardState> {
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

  @override
  DashboardState? fromJson(Map<String, dynamic> json) {
    if (!CacheScope.ownedByCurrentUser(json)) return null;
    final o = json['overview'];
    if (o is! Map) return null;
    return DashboardState(
      status: DashboardStatus.success,
      overview: Overview.fromJson(Map<String, dynamic>.from(o)),
    );
  }

  @override
  Map<String, dynamic>? toJson(DashboardState state) {
    final o = state.overview;
    // The cached copy is the current year's; an archived view must not replace it.
    if (o == null || !StatementScope.I.isCurrent) return null;
    return CacheScope.stamp({'overview': o.toJson()});
  }
}
