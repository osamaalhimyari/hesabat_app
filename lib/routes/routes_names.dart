class RoutesNames {
  RoutesNames._();

  static const splash = 'splash';
  static const login = 'login';
  static const signup = 'signup';

  /// Home — the contacts list.
  static const contacts = 'contacts';
  static const addContact = 'add-contact';

  /// Contact detail (current + archived ledger tabs).
  static const contactDetail = 'contact-detail';

  /// Read-only view of a single (archived) ledger.
  static const ledgerView = 'ledger-view';

  /// Add/edit a transaction (extra carries `{ ledgerId, existing? }`).
  static const transactionForm = 'transaction-form';
}
