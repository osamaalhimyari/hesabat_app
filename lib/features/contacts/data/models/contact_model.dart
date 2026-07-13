import '../../domain/entities/contact.dart';
import '../../domain/entities/currency_balance.dart';

/// Parses the contact JSON (Lucid `contact.serialize()` + an `outstanding`
/// array injected by the controller).
class ContactModel {
  ContactModel._();

  static Contact fromJson(Map<String, dynamic> json) {
    return Contact(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      phone: _nullableString(json['phone']),
      photoUrl: _nullableString(json['photoUrl']),
      source: json['source']?.toString() ?? 'manual',
      outstanding: _balances(json['outstanding']),
      held: _balances(json['held']),
    );
  }

  static List<CurrencyBalance> _balances(dynamic value) {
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
