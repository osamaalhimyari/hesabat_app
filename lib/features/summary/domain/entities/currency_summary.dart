import 'package:equatable/equatable.dart';

/// Per-currency lend/borrow/receipt/expense totals + the signed net, for the
/// summary chart.
class CurrencySummary extends Equatable {
  final String currency;
  final int lendMinor;
  final int borrowMinor;
  final int receiptMinor;
  final int expenseMinor;
  final int netMinor;

  /// 'owed_to_user' | 'owed_by_user' | 'settled'
  final String direction;

  const CurrencySummary({
    required this.currency,
    required this.lendMinor,
    required this.borrowMinor,
    required this.receiptMinor,
    required this.expenseMinor,
    required this.netMinor,
    required this.direction,
  });

  bool get isEmpty => lendMinor == 0 && borrowMinor == 0 && receiptMinor == 0 && expenseMinor == 0;

  @override
  List<Object?> get props =>
      [currency, lendMinor, borrowMinor, receiptMinor, expenseMinor, netMinor, direction];
}
