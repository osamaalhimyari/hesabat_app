import '/core/localization/translation_keys.dart';

/// The eleven money-movement types of the accounting spec.
///
/// Three independent ledgers derive from these:
///  * **Cash** — see [cashSign]: receipt/borrow/repayment_received/hold_withdraw
///    add cash; expense/lend/repayment_made/hold_deposit remove cash;
///    hold_spend and the two due types never touch the wallet.
///  * **Debt** (per person) — see [debtSign]: lend/repayment_made/due_to_me mean
///    they owe the user more (+1); borrow/repayment_received/due_from_me mean
///    the user owes more (−1).
///  * **Held** (per person) — see [holdSign]: the user's own money kept with the
///    contact (custody/أمانة): hold_deposit +1, hold_withdraw/hold_spend −1.
///
/// The two **due** types record a debt for money that never changed hands — the
/// unpaid part of a salary, goods taken on credit. They are what lend/borrow
/// cannot express, because those also move the wallet.
enum TxType {
  lend,
  borrow,
  receipt,
  expense,
  repaymentReceived,
  repaymentMade,
  holdDeposit,
  holdWithdraw,
  holdSpend,
  dueToMe,
  dueFromMe;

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
      case 'hold_deposit':
        return TxType.holdDeposit;
      case 'hold_withdraw':
        return TxType.holdWithdraw;
      case 'hold_spend':
        return TxType.holdSpend;
      case 'due_to_me':
        return TxType.dueToMe;
      case 'due_from_me':
        return TxType.dueFromMe;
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
    TxType.holdDeposit => 'hold_deposit',
    TxType.holdWithdraw => 'hold_withdraw',
    TxType.holdSpend => 'hold_spend',
    TxType.dueToMe => 'due_to_me',
    TxType.dueFromMe => 'due_from_me',
    _ => name,
  };

  /// Contribution to the per-person debt ledger.
  /// Positive ⇒ they owe the user more. Cash/hold types never move debt.
  int get debtSign => switch (this) {
    TxType.lend => 1,
    TxType.repaymentMade => 1,
    TxType.dueToMe => 1,
    TxType.borrow => -1,
    TxType.repaymentReceived => -1,
    TxType.dueFromMe => -1,
    TxType.receipt => 0,
    TxType.expense => 0,
    TxType.holdDeposit => 0,
    TxType.holdWithdraw => 0,
    TxType.holdSpend => 0,
  };

  /// Contribution to the user's cash wallet.
  int get cashSign => switch (this) {
    TxType.receipt => 1,
    TxType.borrow => 1,
    TxType.repaymentReceived => 1,
    TxType.holdWithdraw => 1,
    TxType.expense => -1,
    TxType.lend => -1,
    TxType.repaymentMade => -1,
    TxType.holdDeposit => -1,
    // Held money consumed on the user's behalf — the wallet never sees it.
    TxType.holdSpend => 0,
    // The whole point of the due types: a debt is recorded, but no money
    // changed hands, so the wallet must not move by a single unit.
    TxType.dueToMe => 0,
    TxType.dueFromMe => 0,
  };

  /// Contribution to "my money with him" (custody/أمانة).
  int get holdSign => switch (this) {
    TxType.holdDeposit => 1,
    TxType.holdWithdraw => -1,
    TxType.holdSpend => -1,
    TxType.lend => 0,
    TxType.borrow => 0,
    TxType.receipt => 0,
    TxType.expense => 0,
    TxType.repaymentReceived => 0,
    TxType.repaymentMade => 0,
    TxType.dueToMe => 0,
    TxType.dueFromMe => 0,
  };

  /// The six types that require a person and move the debt ledger.
  bool get isDebtType => debtSign != 0;

  /// The three custody types (money the user keeps with a contact).
  bool get isHoldType => holdSign != 0;

  /// The two due types: a debt recorded for money that never changed hands.
  bool get isDueType => this == TxType.dueToMe || this == TxType.dueFromMe;

  /// Whether any money physically moved — cash in/out of the wallet, or in/out
  /// of what a contact holds. False for the due types, which record a claim
  /// only. Money-moved totals (a ledger's received/gave footer) must gate on
  /// this, or a due would be counted as cash that was never handed over.
  bool get movesMoney => cashSign != 0 || holdSign != 0;

  /// Flow of actual money: the cash flow when the wallet moves, else the held
  /// flow (so hold_spend renders as an outflow, not nothing). Zero for dues —
  /// see [displaySign] for placing those on screen.
  int get flowSign => cashSign != 0 ? cashSign : holdSign;

  /// Which side of the ledger a row is shown on. Follows the money when money
  /// moved; for a due, follows the debt instead (a due in my favour reads as a
  /// row in my favour, even though nothing was received).
  int get displaySign => movesMoney ? flowSign : debtSign;

  /// True when this entry adds to the user's cash wallet (money to me).
  bool get isCashInflow => cashSign > 0;

  String get labelKey => switch (this) {
    TxType.lend => TranslationKeys.lend,
    TxType.borrow => TranslationKeys.borrow,
    TxType.receipt => TranslationKeys.receipt,
    TxType.expense => TranslationKeys.expense,
    TxType.repaymentReceived => TranslationKeys.repaymentReceived,
    TxType.repaymentMade => TranslationKeys.repaymentMade,
    TxType.holdDeposit => TranslationKeys.holdDeposit,
    TxType.holdWithdraw => TranslationKeys.holdWithdraw,
    TxType.holdSpend => TranslationKeys.holdSpend,
    TxType.dueToMe => TranslationKeys.dueToMe,
    TxType.dueFromMe => TranslationKeys.dueFromMe,
  };

  /// Short explanatory note shown under the type controls in the form.
  String get noteKey => switch (this) {
    TxType.lend => TranslationKeys.noteLend,
    TxType.borrow => TranslationKeys.noteBorrow,
    TxType.receipt => TranslationKeys.noteReceipt,
    TxType.expense => TranslationKeys.noteExpense,
    TxType.repaymentReceived => TranslationKeys.noteRepaymentReceived,
    TxType.repaymentMade => TranslationKeys.noteRepaymentMade,
    TxType.holdDeposit => TranslationKeys.noteHoldDeposit,
    TxType.holdWithdraw => TranslationKeys.noteHoldWithdraw,
    TxType.holdSpend => TranslationKeys.noteHoldSpend,
    TxType.dueToMe => TranslationKeys.noteDueToMe,
    TxType.dueFromMe => TranslationKeys.noteDueFromMe,
  };
}
