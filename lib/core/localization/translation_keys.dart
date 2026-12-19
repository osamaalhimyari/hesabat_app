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
  static const repaymentReceived = 'repayment_received';
  static const repaymentMade = 'repayment_made';

  // Simplified money-direction controls (Give/Take + a debt toggle)
  static const give = 'give';
  static const take = 'take';
  static const countAsDebt = 'count_as_debt';
  static const countAsDebtNote = 'count_as_debt_note';

  // Custody / money held with a contact (أمانة)
  static const holdDeposit = 'hold_deposit';
  static const holdWithdraw = 'hold_withdraw';
  static const holdSpend = 'hold_spend';
  static const noteHoldDeposit = 'note_hold_deposit';
  static const noteHoldWithdraw = 'note_hold_withdraw';
  static const noteHoldSpend = 'note_hold_spend';
  static const kindWallet = 'kind_wallet';
  static const kindDebt = 'kind_debt';
  static const kindHeld = 'kind_held';
  static const keepWithHim = 'keep_with_him';
  static const takeBack = 'take_back';
  static const paidOutForMe = 'paid_out_for_me';
  static const heldWithHim = 'held_with_him';
  static const withOthers = 'with_others';
  static const insufficientHeld = 'insufficient_held';
  static const heldOutstanding = 'held_outstanding';

  // Dues — a debt for money that never passed through the wallet
  static const dueToMe = 'due_to_me';
  static const dueFromMe = 'due_from_me';
  static const noteDueToMe = 'note_due_to_me';
  static const noteDueFromMe = 'note_due_from_me';
  static const kindDues = 'kind_dues';

  // Per-type explanatory note cards (shown under the type picker)
  static const noteLend = 'note_lend';
  static const noteBorrow = 'note_borrow';
  static const noteReceipt = 'note_receipt';
  static const noteExpense = 'note_expense';
  static const noteRepaymentReceived = 'note_repayment_received';
  static const noteRepaymentMade = 'note_repayment_made';

  // Person picker (required for the four debt types)
  static const selectPerson = 'select_person';

  // General entry: link a contact (informational), currency
  static const linkContact = 'link_contact';
  static const currency = 'currency';
  static const allCurrencies = 'all_currencies';
  static const contactRequired = 'contact_required';

  // Categories
  static const categories = 'categories';
  static const category = 'category';
  static const addCategory = 'add_category';
  static const categoryName = 'category_name';
  static const noCategories = 'no_categories';
  static const none = 'none';
  static const categoryExists = 'category_exists';

  // Dashboard / overview
  static const overview = 'overview';
  static const myMoney = 'my_money';
  static const toPay = 'to_pay';
  static const toReceive = 'to_receive';
  static const netWorth = 'net_worth';

  // Account (contact) header rings
  static const received = 'received';
  static const gave = 'gave';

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
  static const close = 'close';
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

  // Contact edit/delete + yearly statements
  static const editContact = 'edit_contact';
  static const deleteContact = 'delete_contact';
  static const deleteContactConfirm = 'delete_contact_confirm';
  static const contactHasEntries = 'contact_has_entries';
  static const deleteEverything = 'delete_everything';
  static const years = 'years';
  static const currentYear = 'current_year';
  static const allYears = 'all_years';
  static const allYearsNote = 'all_years_note';
  static const startNewYear = 'start_new_year';
  static const startNewYearNote = 'start_new_year_note';
  static const yearName = 'year_name';
  static const yearLastDay = 'year_last_day';
  static const archiveYear = 'archive_year';
  static const yearClosed = 'year_closed';
  static const reopenYear = 'reopen_year';
  static const reopenYearConfirm = 'reopen_year_confirm';
  static const archivedYearViewOnly = 'archived_year_view_only';
  static const backToCurrentYear = 'back_to_current_year';
  static const previousBalance = 'previous_balance';
  static const periodClosed = 'period_closed';
  static const statementEmpty = 'statement_empty';
  static const statementOverlap = 'statement_overlap';
  static const notLatestStatement = 'not_latest_statement';
  static const invalidDate = 'invalid_date';

  // Simplified entry form + contact screen
  static const moreOptions = 'more_options';
  static const personOptional = 'person_optional';
  static const onlyMe = 'only_me';
  static const moneyOut = 'money_out';
  static const moneyIn = 'money_in';
  static const iGaveHim = 'i_gave_him';
  static const iTookFromHim = 'i_took_from_him';
  static const addCurrency = 'add_currency';

  // Errors
  static const errorUnknown = 'error_unknown';
  static const errorTimeout = 'error_timeout';
  static const errorNoInternet = 'error_no_internet';
  static const errorNotFound = 'error_not_found';
  static const errorServer = 'error_server';
  static const errorRequestFailed = 'error_request_failed';
  static const unauthorized = 'unauthorized';
  static const validationFailed = 'validation_failed';
  static const repaymentExceedsDebt = 'repayment_exceeds_debt';
  static const cashNegativeWarn = 'cash_negative_warn';
  static const invalidCredentials = 'invalid_credentials';
  static const fieldRequired = 'field_required';
  static const emailInvalid = 'email_invalid';
  static const passwordTooShort = 'password_too_short';
  static const passwordsDontMatch = 'passwords_dont_match';
}
