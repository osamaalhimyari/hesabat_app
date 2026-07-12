/// Stable translation keys. Failures carry these (not translated strings), so
/// the widget tree owns the locale lookup via `context.tr(key)`.
class TranslationKeys {
  TranslationKeys._();

  // App
  static const appName = 'app_name';

  // Common actions
  static const save = 'save';
  static const cancel = 'cancel';
  static const delete = 'delete';
  static const add = 'add';
  static const retry = 'retry';
  static const logout = 'logout';
  static const search = 'search';

  // Auth
  static const loginTitle = 'login_title';
  static const signupTitle = 'signup_title';
  static const fullName = 'full_name';
  static const email = 'email';
  static const password = 'password';
  static const confirmPassword = 'confirm_password';
  static const loginCta = 'login_cta';
  static const signupCta = 'signup_cta';
  static const noAccountPrompt = 'no_account_prompt';
  static const haveAccountPrompt = 'have_account_prompt';

  // Contacts
  static const contactsTitle = 'contacts_title';
  static const noContacts = 'no_contacts';
  static const addContact = 'add_contact';
  static const contactName = 'contact_name';
  static const phone = 'phone';
  static const owesYou = 'owes_you';
  static const youOwe = 'you_owe';
  static const settled = 'settled';

  // Transaction types
  static const lend = 'lend';
  static const borrow = 'borrow';
  static const receipt = 'receipt';
  static const expense = 'expense';

  // Per-type explanatory note cards (shown under the type picker)
  static const lendNote = 'lend_note';
  static const borrowNote = 'borrow_note';
  static const receiptNote = 'receipt_note';
  static const expenseNote = 'expense_note';
  static const receiptNoteSettle = 'receipt_note_settle';
  static const expenseNoteSettle = 'expense_note_settle';

  // Settle-a-debt toggle + person picker (personal receipt/expense)
  static const settleDebt = 'settle_debt';
  static const settleDebtHint = 'settle_debt_hint';
  static const selectPerson = 'select_person';

  // Dashboard / overview
  static const overview = 'overview';
  static const myMoney = 'my_money';
  static const toPay = 'to_pay';
  static const toReceive = 'to_receive';

  // Global transactions feed
  static const allTransactions = 'all_transactions';
  static const personal = 'personal';
  static const overallBalance = 'overall_balance';
  static const addEntry = 'add_entry';

  // Ledgers & transactions
  static const currentLedger = 'current_ledger';
  static const archivedLedgers = 'archived_ledgers';
  static const noEntries = 'no_entries';
  static const noArchivedLedgers = 'no_archived_ledgers';
  static const archiveLedger = 'archive_ledger';
  static const startNewLedger = 'start_new_ledger';
  static const reopenLedger = 'reopen_ledger';
  static const ledgerActions = 'ledger_actions';
  static const addTransaction = 'add_transaction';
  static const editTransaction = 'edit_transaction';
  static const amount = 'amount';
  static const date = 'date';
  static const note = 'note';
  static const transactionType = 'transaction_type';
  static const deleteTransactionConfirm = 'delete_transaction_confirm';
  static const colDate = 'col_date';
  static const colType = 'col_type';
  static const colIn = 'col_in';
  static const colOut = 'col_out';
  static const colBalance = 'col_balance';
  static const totalIn = 'total_in';
  static const totalOut = 'total_out';
  static const net = 'net';
  static const openedOn = 'opened_on';
  static const closedOn = 'closed_on';
  static const amountPositive = 'amount_positive';

  // Settings
  static const settings = 'settings';
  static const preferences = 'preferences';
  static const account = 'account';
  static const language = 'language';
  static const theme = 'theme';
  static const themeSystem = 'theme_system';
  static const themeLight = 'theme_light';
  static const themeDark = 'theme_dark';
  static const defaultCurrency = 'default_currency';
  static const defaultCurrencyNote = 'default_currency_note';
  static const selectCurrency = 'select_currency';
  static const searchCurrency = 'search_currency';
  static const logoutConfirm = 'logout_confirm';
  static const unsupportedCurrency = 'unsupported_currency';

  // Phone-contacts import
  static const importFromPhone = 'import_from_phone';
  static const importContactsTitle = 'import_contacts_title';
  static const contactsPermissionRationale = 'contacts_permission_rationale';
  static const contactsPermissionDenied = 'contacts_permission_denied';
  static const grantContactsAccess = 'grant_contacts_access';
  static const openSettings = 'open_settings';
  static const tryAgain = 'try_again';
  static const selectAll = 'select_all';
  static const clearAll = 'clear_all';
  static const nSelected = 'n_selected';
  static const importAction = 'import_action';
  static const importResult = 'import_result';
  static const noDeviceContacts = 'no_device_contacts';
  static const manualAddInstead = 'manual_add_instead';

  // Errors
  static const errorUnknown = 'error_unknown';
  static const errorTimeout = 'error_timeout';
  static const errorNoInternet = 'error_no_internet';
  static const errorNotFound = 'error_not_found';
  static const errorServer = 'error_server';
  static const errorRequestFailed = 'error_request_failed';
  static const unauthorized = 'unauthorized';
  static const validationFailed = 'validation_failed';
  static const invalidCredentials = 'invalid_credentials';
  static const fieldRequired = 'field_required';
  static const emailInvalid = 'email_invalid';
  static const passwordTooShort = 'password_too_short';
  static const passwordsDontMatch = 'passwords_dont_match';
}
