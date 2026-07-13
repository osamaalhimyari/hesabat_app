import 'package:equatable/equatable.dart';

import 'currency_balance.dart';

class Contact extends Equatable {
  final int id;
  final String name;
  final String? phone;
  final String? photoUrl;
  final String source; // 'manual' | 'imported'
  final List<CurrencyBalance> outstanding;

  /// The user's own money kept with this contact (custody/أمانة), per currency.
  final List<CurrencyBalance> held;

  const Contact({
    required this.id,
    required this.name,
    this.phone,
    this.photoUrl,
    this.source = 'manual',
    this.outstanding = const [],
    this.held = const [],
  });

  /// The balance shown on the contact row — the first (default) currency.
  CurrencyBalance? get primaryBalance => outstanding.isEmpty ? null : outstanding.first;

  /// The held balance shown on the contact row — the first currency.
  CurrencyBalance? get primaryHeld => held.isEmpty ? null : held.first;

  bool get hasMultipleCurrencies => outstanding.length > 1;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'photoUrl': photoUrl,
        'source': source,
        'outstanding': outstanding.map((e) => e.toJson()).toList(),
        'held': held.map((e) => e.toJson()).toList(),
      };

  static List<CurrencyBalance> _balances(dynamic v) => v is List
      ? v
          .whereType<Map>()
          .map((m) => CurrencyBalance.fromJson(Map<String, dynamic>.from(m)))
          .toList()
      : const [];

  static Contact fromJson(Map<String, dynamic> j) => Contact(
        id: (j['id'] as num?)?.toInt() ?? 0,
        name: j['name']?.toString() ?? '',
        phone: j['phone']?.toString(),
        photoUrl: j['photoUrl']?.toString(),
        source: j['source']?.toString() ?? 'manual',
        outstanding: _balances(j['outstanding']),
        // Missing in caches written before the custody feature — defaults empty.
        held: _balances(j['held']),
      );

  @override
  List<Object?> get props => [id, name, phone, photoUrl, source, outstanding, held];
}
