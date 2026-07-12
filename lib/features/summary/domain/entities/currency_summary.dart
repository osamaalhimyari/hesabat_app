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
    required this.direction,
  });

  bool get isEmpty =>
      lendMinor == 0 &&
      borrowMinor == 0 &&
      receiptMinor == 0 &&
      expenseMinor == 0 &&
      repaymentReceivedMinor == 0 &&
      repaymentMadeMinor == 0;

  /// Total money that came to the user in this ledger: what they took/received
  /// from the contact + repayments the contact made back.
  int get receivedMinor => borrowMinor + repaymentReceivedMinor + receiptMinor;

  /// Total money the user handed out in this ledger.
  int get gaveMinor => lendMinor + repaymentMadeMinor + expenseMinor;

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
        direction,
      ];
}
