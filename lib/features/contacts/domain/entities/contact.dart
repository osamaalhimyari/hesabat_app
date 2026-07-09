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

  @override
  List<Object?> get props => [id, name, phone, photoUrl, source, outstanding];
}
