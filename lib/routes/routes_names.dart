class RoutesNames {
  RoutesNames._();

  static const splash = 'splash';
  static const login = 'login';
  static const signup = 'signup';

  /// Home — the contacts list.
  static const contacts = 'contacts';
  static const addContact = 'add-contact';

  /// Edit a contact's name/phone (extra carries the [Contact]).
  static const editContact = 'edit-contact';

  /// Import contacts from the device address book.
  static const importContacts = 'import-contacts';

  /// App settings (language, theme, default currency, account, logout).
  static const settings = 'settings';

  /// Contact detail (current + archived ledger tabs).
  static const contactDetail = 'contact-detail';

  /// Read-only view of a single (archived) ledger.
  static const ledgerView = 'ledger-view';

  /// Add/edit a transaction (extra carries `{ ledgerId, existing? }`).
  static const transactionForm = 'transaction-form';

  /// Global feed of every transaction (personal + debt).
  static const allTransactions = 'all-transactions';

  /// Add/edit a personal (contact-less) entry (extra carries `{ existing? }`).
  static const globalTransactionForm = 'global-transaction-form';
}
