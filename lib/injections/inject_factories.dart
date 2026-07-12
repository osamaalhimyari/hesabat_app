import 'package:get_it/get_it.dart';

import '/features/categories/injections/categories_injection.dart';
import '/features/contacts/injections/contacts_injection.dart';
import '/features/dashboard/injections/dashboard_injection.dart';
import '/features/ledgers/injections/ledgers_injection.dart';
import '/features/settings/injections/settings_injection.dart';
import '/features/summary/injections/summary_injection.dart';
import '/features/transactions/injections/transactions_injection.dart';

/// Page-scoped factories — fresh each time a page/cubit is requested.
Future<void> initFactories(GetIt sl) async {
  await injectCategoriesFactories(sl);
  await injectContactsFactories(sl);
  await injectLedgersFactories(sl);
  await injectTransactionsFactories(sl);
  await injectSummaryFactories(sl);
  await injectDashboardFactories(sl);
  await injectSettingsFactories(sl);
}
