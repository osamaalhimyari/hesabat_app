import 'package:equatable/equatable.dart';

import 'transaction_type.dart';

class Transaction extends Equatable {
  final int id;
  final int ledgerId;
  final TxType type;
  final int amountMinor;
  final String amountDisplay;
  final String currency;
  final DateTime occurredAt;
  final String? note;
  final String? attachmentUrl;

  const Transaction({
    required this.id,
    required this.ledgerId,
    required this.type,
    required this.amountMinor,
    required this.amountDisplay,
    required this.currency,
    required this.occurredAt,
    this.note,
    this.attachmentUrl,
  });

  /// Signed contribution to the ledger balance.
  int get signedMinor => amountMinor * type.sign;

  @override
  List<Object?> get props =>
      [id, ledgerId, type, amountMinor, currency, occurredAt, note, attachmentUrl];
}
