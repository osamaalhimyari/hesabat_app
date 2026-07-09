import 'package:equatable/equatable.dart';

import '../../domain/entities/currency_summary.dart';

enum SummaryStatus { initial, loading, success, failure }

class SummaryState extends Equatable {
  const SummaryState({
    this.status = SummaryStatus.initial,
    this.summaries = const [],
    this.errorKey,
  });

  final SummaryStatus status;
  final List<CurrencySummary> summaries;
  final String? errorKey;

  /// The default/primary currency shown in the header chart.
  CurrencySummary? get primary => summaries.isEmpty ? null : summaries.first;

  SummaryState copyWith({
    SummaryStatus? status,
    List<CurrencySummary>? summaries,
    String? errorKey,
    bool clearError = false,
  }) {
    return SummaryState(
      status: status ?? this.status,
      summaries: summaries ?? this.summaries,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
    );
  }

  @override
  List<Object?> get props => [status, summaries, errorKey];
}
