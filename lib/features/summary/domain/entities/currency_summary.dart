import 'package:equatable/equatable.dart';

/// Per-currency totals (all six transaction types) + the signed net, for the
/// contact header rings.
class CurrencySummary extends Equatable {
  final String currency;
  final int lendMinor;
  final int borrowMinor;
  final int receiptMinor;
  final int expenseMinor;
  final int repaymentReceivedMinor;
  final int repaymentMadeMinor;
  final int netMinor;

  /// "My money with him" (custody/أمانة) for this currency.
  final int heldMinor;

  /// 'owed_to_user' | 'owed_by_user' | 'settled'
  final String direction;

  const CurrencySummary({
    required this.currency,
    required this.lendMinor,
    required this.borrowMinor,
    required this.receiptMinor,
    required this.expenseMinor,
    this.repaymentReceivedMinor = 0,
    this.repaymentMadeMinor = 0,
    required this.netMinor,
    this.heldMinor = 0,
    required this.direction,
  });

  bool get isEmpty =>
      lendMinor == 0 &&
      borrowMinor == 0 &&
      receiptMinor == 0 &&
      expenseMinor == 0 &&
      repaymentReceivedMinor == 0 &&
      repaymentMadeMinor == 0 &&
      heldMinor == 0;

  /// Total money actually received by the user (gifts/revenue only).
  /// Excludes borrows and repayments — those are pure debt mechanics.
  int get receivedMinor => receiptMinor;

  /// Total money actually given by the user (expenses only).
  /// Excludes lending and repayments — those are pure debt mechanics.
  int get gaveMinor => expenseMinor;

  @override
  List<Object?> get props => [
    currency,
    lendMinor,
    borrowMinor,
    receiptMinor,
    expenseMinor,
    repaymentReceivedMinor,
    repaymentMadeMinor,
    netMinor,
    heldMinor,
    direction,
  ];
}
