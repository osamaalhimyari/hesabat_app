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

  @override
  List<Object?> get props => [id, contactId, title, currency, status, openedAt, closedAt, balance];
}
