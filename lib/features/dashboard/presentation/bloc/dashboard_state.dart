import 'package:equatable/equatable.dart';

import '../../domain/entities/overview.dart';

enum DashboardStatus { initial, loading, success, failure }

class DashboardState extends Equatable {
  const DashboardState({
    this.status = DashboardStatus.initial,
    this.overview,
    this.errorKey,
  });

  final DashboardStatus status;
  final Overview? overview;
  final String? errorKey;

  DashboardState copyWith({
    DashboardStatus? status,
    Overview? overview,
    String? errorKey,
    bool clearError = false,
  }) {
    return DashboardState(
      status: status ?? this.status,
      overview: overview ?? this.overview,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
    );
  }

  @override
  List<Object?> get props => [status, overview, errorKey];
}
