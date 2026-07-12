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

  /// Optional category tag (managed in Settings).
  final int? categoryId;
  final String? categoryName;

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
    this.categoryId,
    this.categoryName,
  });

  /// True when this is a personal cash entry (no contact/ledger attached).
  bool get isPersonal => ledgerId == null;

  /// Signed contribution to the per-person debt ledger.
  /// 0 for receipt/expense (they never touch debt).
  int get signedMinor => amountMinor * type.debtSign;

  /// Signed contribution to the user's cash wallet.
  int get cashSignedMinor => amountMinor * type.cashSign;

  Map<String, dynamic> toJson() => {
        'id': id,
        'ledgerId': ledgerId,
        'contactId': contactId,
        'contactName': contactName,
        'type': type.apiValue,
        'amountMinor': amountMinor,
        'amountDisplay': amountDisplay,
        'currency': currency,
        'occurredAt': occurredAt.toIso8601String(),
        'note': note,
        'attachmentUrl': attachmentUrl,
        'categoryId': categoryId,
        'categoryName': categoryName,
      };

  static Transaction fromJson(Map<String, dynamic> j) => Transaction(
        id: (j['id'] as num?)?.toInt() ?? 0,
        ledgerId: (j['ledgerId'] as num?)?.toInt(),
        contactId: (j['contactId'] as num?)?.toInt(),
        contactName: j['contactName']?.toString(),
        type: TxType.fromString(j['type']?.toString()),
        amountMinor: (j['amountMinor'] as num?)?.toInt() ?? 0,
        amountDisplay: j['amountDisplay']?.toString() ?? '0',
        currency: j['currency']?.toString() ?? 'USD',
        occurredAt: DateTime.tryParse(j['occurredAt']?.toString() ?? '') ?? DateTime(2000),
        note: j['note']?.toString(),
        attachmentUrl: j['attachmentUrl']?.toString(),
        categoryId: (j['categoryId'] as num?)?.toInt(),
        categoryName: j['categoryName']?.toString(),
      );

  @override
  List<Object?> get props => [
        id,
        ledgerId,
        contactId,
        contactName,
        type,
        amountMinor,
        currency,
        occurredAt,
        note,
        attachmentUrl,
        categoryId,
        categoryName,
      ];
}
