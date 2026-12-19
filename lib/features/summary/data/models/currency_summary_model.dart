import '../../domain/entities/currency_summary.dart';

/// Parses one entry of the summary response:
/// `{ currency, totals:{lend:{minor..}, borrow:{..}, receipt:{..}, expense:{..}}, net:{minor,direction} }`.
class CurrencySummaryModel {
  CurrencySummaryModel._();

  static CurrencySummary fromJson(Map<String, dynamic> json) {
    final totals = json['totals'] is Map ? Map<String, dynamic>.from(json['totals']) : const {};
    final net = json['net'] is Map ? Map<String, dynamic>.from(json['net']) : const {};
    return CurrencySummary(
      currency: json['currency']?.toString() ?? 'USD',
      lendMinor: _minor(totals['lend']),
      borrowMinor: _minor(totals['borrow']),
      receiptMinor: _minor(totals['receipt']),
      expenseMinor: _minor(totals['expense']),
      repaymentReceivedMinor: _minor(totals['repaymentReceived'] ?? totals['repayment_received']),
      repaymentMadeMinor: _minor(totals['repaymentMade'] ?? totals['repayment_made']),
      // Absent from responses older than the due types → 0.
      dueToMeMinor: _minor(totals['dueToMe'] ?? totals['due_to_me']),
      dueFromMeMinor: _minor(totals['dueFromMe'] ?? totals['due_from_me']),
      netMinor: _minor(net),
      // `held` is absent from responses older than the custody feature → 0.
      heldMinor: _minor(json['held']),
      // Balance carried in from earlier years; absent on older servers → 0.
      openingMinor: _minor(json['opening']),
      direction: net['direction']?.toString() ?? 'settled',
    );
  }

  static int _minor(dynamic moneyObj) {
    if (moneyObj is Map) {
      return (moneyObj['minor'] as num?)?.toInt() ?? 0;
    }
    if (moneyObj is num) return moneyObj.toInt();
    return 0;
  }
}
