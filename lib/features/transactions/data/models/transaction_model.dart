import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_type.dart';

/// Parses a transaction row. Money arrives as the `amount` object
/// `{ minor, currency, display }` (see the backend serializer).
class TransactionModel {
  TransactionModel._();

  static Transaction fromJson(Map<String, dynamic> json) {
    var minor = 0;
    var display = '0';
    var currency = json['currency']?.toString() ?? 'USD';

    final amount = json['amount'];
    if (amount is Map) {
      final m = Map<String, dynamic>.from(amount);
      minor = (m['minor'] as num?)?.toInt() ?? 0;
      display = m['display']?.toString() ?? display;
      currency = m['currency']?.toString() ?? currency;
    }

    return Transaction(
      id: (json['id'] as num).toInt(),
      // Personal (cash-wallet) rows have no ledger — must be nullable.
      ledgerId: (json['ledgerId'] as num?)?.toInt(),
      contactId: (json['contactId'] as num?)?.toInt(),
      contactName: _nullableString(json['contactName']),
      type: TxType.fromString(json['type']?.toString()),
      amountMinor: minor,
      amountDisplay: display,
      currency: currency,
      occurredAt: DateTime.tryParse(json['occurredAt']?.toString() ?? '') ?? DateTime.now(),
      note: _nullableString(json['note']),
      attachmentUrl: _nullableString(json['attachmentUrl']),
      categoryId: (json['categoryId'] as num?)?.toInt(),
      categoryName: _nullableString(json['categoryName']),
    );
  }

  static String? _nullableString(dynamic v) {
    if (v == null) return null;
    final s = v.toString();
    return s.isEmpty ? null : s;
  }
}
