import 'package:equatable/equatable.dart';

import '/features/contacts/domain/entities/currency_balance.dart';

class Ledger extends Equatable {
  final int id;
  final int contactId;
  final String? title;
  final String currency;
  final String status; // 'active' | 'archived'
  final DateTime openedAt;
  final DateTime? closedAt;
  final List<CurrencyBalance> balance;

  const Ledger({
    required this.id,
    required this.contactId,
    this.title,
    required this.currency,
    required this.status,
    required this.openedAt,
    this.closedAt,
    this.balance = const [],
  });

  bool get isActive => status == 'active';

  CurrencyBalance? get primaryBalance => balance.isEmpty ? null : balance.first;

  Map<String, dynamic> toJson() => {
        'id': id,
        'contactId': contactId,
        'title': title,
        'currency': currency,
        'status': status,
        'openedAt': openedAt.toIso8601String(),
        'closedAt': closedAt?.toIso8601String(),
        'balance': balance.map((b) => b.toJson()).toList(),
      };

  static Ledger fromJson(Map<String, dynamic> j) => Ledger(
        id: (j['id'] as num?)?.toInt() ?? 0,
        contactId: (j['contactId'] as num?)?.toInt() ?? 0,
        title: j['title']?.toString(),
        currency: j['currency']?.toString() ?? 'USD',
        status: j['status']?.toString() ?? 'active',
        openedAt: DateTime.tryParse(j['openedAt']?.toString() ?? '') ?? DateTime(2000),
        closedAt: DateTime.tryParse(j['closedAt']?.toString() ?? ''),
        balance: (j['balance'] as List?)
                ?.whereType<Map>()
                .map((m) => CurrencyBalance.fromJson(Map<String, dynamic>.from(m)))
                .toList() ??
            const [],
      );

  @override
  List<Object?> get props => [id, contactId, title, currency, status, openedAt, closedAt, balance];
}
