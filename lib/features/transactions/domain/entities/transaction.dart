import 'package:equatable/equatable.dart';

import 'transaction_type.dart';

class Transaction extends Equatable {
  final int id;

  /// The ledger this entry belongs to, or `null` for a PERSONAL cash entry
  /// (a receipt/expense with no contact, moving the user's cash wallet).
  final int? ledgerId;

  /// The contact behind [ledgerId], when known (populated by the global feed).
  final int? contactId;

  /// The contact's display name, when known (populated by the global feed).
  final String? contactName;

  final TxType type;
  final int amountMinor;
  final String amountDisplay;
  final String currency;
  final DateTime occurredAt;
  final String? note;
  final String? attachmentUrl;

  const Transaction({
    required this.id,
    this.ledgerId,
    this.contactId,
    this.contactName,
    required this.type,
    required this.amountMinor,
    required this.amountDisplay,
    required this.currency,
    required this.occurredAt,
    this.note,
    this.attachmentUrl,
  });

  /// True when this is a personal cash entry (no contact/ledger attached).
  bool get isPersonal => ledgerId == null;

  /// Signed contribution to the ledger balance.
  int get signedMinor => amountMinor * type.sign;

  @override
  List<Object?> get props =>
      [id, ledgerId, contactId, contactName, type, amountMinor, currency, occurredAt, note, attachmentUrl];
}
