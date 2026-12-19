import 'package:equatable/equatable.dart';

/// Per-currency totals per transaction type + the signed net, for the contact
/// header rings.
class CurrencySummary extends Equatable {
  final String currency;
  final int lendMinor;
  final int borrowMinor;
  final int receiptMinor;
  final int expenseMinor;
  final int repaymentReceivedMinor;
  final int repaymentMadeMinor;

  /// Debts recorded without money changing hands (e.g. unpaid salary).
  final int dueToMeMinor;
  final int dueFromMeMinor;
  final int netMinor;

  /// "My money with him" (custody/أمانة) for this currency.
  final int heldMinor;

  /// The part of [netMinor] carried in from earlier years (0 for all time).
  final int openingMinor;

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
    this.dueToMeMinor = 0,
    this.dueFromMeMinor = 0,
    required this.netMinor,
    this.heldMinor = 0,
    this.openingMinor = 0,
    required this.direction,
  });

  bool get isEmpty =>
      lendMinor == 0 &&
      borrowMinor == 0 &&
      receiptMinor == 0 &&
      expenseMinor == 0 &&
      repaymentReceivedMinor == 0 &&
      repaymentMadeMinor == 0 &&
      dueToMeMinor == 0 &&
      dueFromMeMinor == 0 &&
      heldMinor == 0 &&
      netMinor == 0;

  /// Total money actually received by the user (gifts/revenue only).
  /// Excludes borrows and repayments — those are pure debt mechanics.
  int get receivedMinor => receiptMinor;

  /// Total money actually given by the user (expenses only).
  /// Excludes lending and repayments — those are pure debt mechanics.
  int get gaveMinor => expenseMinor;

  Map<String, dynamic> toJson() => {
    'currency': currency,
    'lendMinor': lendMinor,
    'borrowMinor': borrowMinor,
    'receiptMinor': receiptMinor,
    'expenseMinor': expenseMinor,
    'repaymentReceivedMinor': repaymentReceivedMinor,
    'repaymentMadeMinor': repaymentMadeMinor,
    'dueToMeMinor': dueToMeMinor,
    'dueFromMeMinor': dueFromMeMinor,
    'netMinor': netMinor,
    'heldMinor': heldMinor,
    'openingMinor': openingMinor,
    'direction': direction,
  };

  static CurrencySummary fromJson(Map<String, dynamic> j) => CurrencySummary(
    currency: j['currency']?.toString() ?? 'USD',
    lendMinor: (j['lendMinor'] as num?)?.toInt() ?? 0,
    borrowMinor: (j['borrowMinor'] as num?)?.toInt() ?? 0,
    receiptMinor: (j['receiptMinor'] as num?)?.toInt() ?? 0,
    expenseMinor: (j['expenseMinor'] as num?)?.toInt() ?? 0,
    repaymentReceivedMinor: (j['repaymentReceivedMinor'] as num?)?.toInt() ?? 0,
    repaymentMadeMinor: (j['repaymentMadeMinor'] as num?)?.toInt() ?? 0,
    // Absent from caches written before the due types existed → 0.
    dueToMeMinor: (j['dueToMeMinor'] as num?)?.toInt() ?? 0,
    dueFromMeMinor: (j['dueFromMeMinor'] as num?)?.toInt() ?? 0,
    netMinor: (j['netMinor'] as num?)?.toInt() ?? 0,
    heldMinor: (j['heldMinor'] as num?)?.toInt() ?? 0,
    openingMinor: (j['openingMinor'] as num?)?.toInt() ?? 0,
    direction: j['direction']?.toString() ?? 'settled',
  );

  @override
  List<Object?> get props => [
    currency,
    lendMinor,
    borrowMinor,
    receiptMinor,
    expenseMinor,
    repaymentReceivedMinor,
    repaymentMadeMinor,
    dueToMeMinor,
    dueFromMeMinor,
    netMinor,
    heldMinor,
    openingMinor,
    direction,
  ];
}
