import 'package:equatable/equatable.dart';

import 'currency_balance.dart';

class Contact extends Equatable {
  final int id;
  final String name;
  final String? phone;
  final String? photoUrl;
  final String source; // 'manual' | 'imported'
  final List<CurrencyBalance> outstanding;

  const Contact({
    required this.id,
    required this.name,
    this.phone,
    this.photoUrl,
    this.source = 'manual',
    this.outstanding = const [],
  });

  /// The balance shown on the contact row — the first (default) currency.
  CurrencyBalance? get primaryBalance => outstanding.isEmpty ? null : outstanding.first;

  bool get hasMultipleCurrencies => outstanding.length > 1;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'photoUrl': photoUrl,
        'source': source,
        'outstanding': outstanding.map((e) => e.toJson()).toList(),
      };

  static Contact fromJson(Map<String, dynamic> j) => Contact(
        id: (j['id'] as num?)?.toInt() ?? 0,
        name: j['name']?.toString() ?? '',
        phone: j['phone']?.toString(),
        photoUrl: j['photoUrl']?.toString(),
        source: j['source']?.toString() ?? 'manual',
        outstanding: j['outstanding'] is List
            ? (j['outstanding'] as List)
                .whereType<Map>()
                .map((m) => CurrencyBalance.fromJson(Map<String, dynamic>.from(m)))
                .toList()
            : const [],
      );

  @override
  List<Object?> get props => [id, name, phone, photoUrl, source, outstanding];
}
