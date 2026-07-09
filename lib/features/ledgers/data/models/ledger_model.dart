import '/features/contacts/domain/entities/currency_balance.dart';
import '../../domain/entities/ledger.dart';

class LedgerModel {
  LedgerModel._();

  static Ledger fromJson(Map<String, dynamic> json) {
    return Ledger(
      id: (json['id'] as num).toInt(),
      contactId: (json['contactId'] as num).toInt(),
      title: _nullableString(json['title']),
      currency: json['currency']?.toString() ?? 'USD',
      status: json['status']?.toString() ?? 'active',
      openedAt: DateTime.tryParse(json['openedAt']?.toString() ?? '') ?? DateTime.now(),
      closedAt: json['closedAt'] == null ? null : DateTime.tryParse(json['closedAt'].toString()),
      balance: _balance(json['balance']),
    );
  }

  static List<CurrencyBalance> _balance(dynamic value) {
    if (value is! List) return const [];
    return value.whereType<Map>().map((m) {
      final map = Map<String, dynamic>.from(m);
      return CurrencyBalance(
        currency: map['currency']?.toString() ?? 'USD',
        balanceMinor: (map['balanceMinor'] as num?)?.toInt() ?? 0,
      );
    }).toList(growable: false);
  }

  static String? _nullableString(dynamic v) {
    if (v == null) return null;
    final s = v.toString();
    return s.isEmpty ? null : s;
  }
}
