import '/core/localization/translation_keys.dart';

/// The four money-movement types. Sign mirrors the backend `signOf()`:
/// lend/expense = +1 (contact owes the user), borrow/receipt = -1.
enum TxType {
  lend,
  borrow,
  receipt,
  expense;

  static TxType fromString(String? s) {
    switch (s) {
      case 'borrow':
        return TxType.borrow;
      case 'receipt':
        return TxType.receipt;
      case 'expense':
        return TxType.expense;
      case 'lend':
      default:
        return TxType.lend;
    }
  }

  String get apiValue => name;

  int get sign => (this == TxType.lend || this == TxType.expense) ? 1 : -1;

  /// True when this entry moves money in the user's favor (In column).
  bool get isInflow => sign > 0;

  String get labelKey => switch (this) {
    TxType.lend => TranslationKeys.lend,
    TxType.borrow => TranslationKeys.borrow,
    TxType.receipt => TranslationKeys.receipt,
    TxType.expense => TranslationKeys.expense,
  };
}
