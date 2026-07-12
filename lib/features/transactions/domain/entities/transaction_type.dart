import '/core/localization/translation_keys.dart';

/// The six money-movement types of the accounting spec.
///
/// Two independent ledgers derive from these:
///  * **Cash** — see [cashSign]: receipt/borrow/repayment_received add cash;
///    expense/lend/repayment_made remove cash.
///  * **Debt** (per person) — see [debtSign]: lend/repayment_made mean they owe
///    the user more (+1); borrow/repayment_received mean the user owes more (−1);
///    receipt/expense never touch debt (0).
enum TxType {
  lend,
  borrow,
  receipt,
  expense,
  repaymentReceived,
  repaymentMade;

  static TxType fromString(String? s) {
    switch (s) {
      case 'lend':
        return TxType.lend;
      case 'borrow':
        return TxType.borrow;
      case 'expense':
        return TxType.expense;
      case 'repayment_received':
        return TxType.repaymentReceived;
      case 'repayment_made':
        return TxType.repaymentMade;
      case 'receipt':
      default:
        // Unknown strings fall back to receipt — harmless (no debt effect).
        return TxType.receipt;
    }
  }

  /// The wire value expected by the backend enum.
  String get apiValue => switch (this) {
    TxType.repaymentReceived => 'repayment_received',
    TxType.repaymentMade => 'repayment_made',
    _ => name,
  };

  /// Contribution to the per-person debt ledger.
  /// Positive ⇒ they owe the user more. Receipt/expense never move debt.
  int get debtSign => switch (this) {
    TxType.lend => 1,
    TxType.repaymentMade => 1,
    TxType.borrow => -1,
    TxType.repaymentReceived => -1,
    TxType.receipt => 0,
    TxType.expense => 0,
  };

  /// Contribution to the user's cash wallet.
  int get cashSign => switch (this) {
    TxType.receipt => 1,
    TxType.borrow => 1,
    TxType.repaymentReceived => 1,
    TxType.expense => -1,
    TxType.lend => -1,
    TxType.repaymentMade => -1,
  };

  /// The four types that require a person and move the debt ledger.
  bool get isDebtType => debtSign != 0;

  /// True when this entry adds to the user's cash wallet (money to me).
  bool get isCashInflow => cashSign > 0;

  String get labelKey => switch (this) {
    TxType.lend => TranslationKeys.lend,
    TxType.borrow => TranslationKeys.borrow,
    TxType.receipt => TranslationKeys.receipt,
    TxType.expense => TranslationKeys.expense,
    TxType.repaymentReceived => TranslationKeys.repaymentReceived,
    TxType.repaymentMade => TranslationKeys.repaymentMade,
  };

  /// Short explanatory note shown under the type chips in the form.
  String get noteKey => switch (this) {
    TxType.lend => TranslationKeys.noteLend,
    TxType.borrow => TranslationKeys.noteBorrow,
    TxType.receipt => TranslationKeys.noteReceipt,
    TxType.expense => TranslationKeys.noteExpense,
    TxType.repaymentReceived => TranslationKeys.noteRepaymentReceived,
    TxType.repaymentMade => TranslationKeys.noteRepaymentMade,
  };
}
