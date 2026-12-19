import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '/features/auth/presentation/bloc/auth/auth_cubit.dart';
import '/features/auth/presentation/bloc/auth/auth_state.dart';
import '/features/auth/presentation/pages/login_page.dart';
import '/features/auth/presentation/pages/signup_page.dart';
import '/features/auth/presentation/pages/splash_page.dart';
import '/features/contacts/domain/entities/contact.dart';
import '/features/contacts/presentation/pages/add_contact_page.dart';
import '/features/contacts/presentation/pages/contacts_page.dart';
import '/features/contacts/presentation/pages/import_contacts_page.dart';
import '/features/ledgers/presentation/pages/contact_detail_page.dart';
import '/features/ledgers/presentation/pages/ledger_view_page.dart';
import '/features/settings/presentation/pages/settings_page.dart';
import '/features/transactions/domain/entities/transaction.dart';
import '/features/transactions/presentation/pages/all_transactions_page.dart';
import '/features/transactions/presentation/pages/transaction_form_page.dart';
import '/injections/injection.dart';
import 'routes_names.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Single [GoRouter] for the app. A redirect driven by [AuthCubit] gates the
/// authenticated area; `refreshListenable` re-evaluates it on every auth change
/// (login, logout, or a 401-triggered forced logout).
final router = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/',
  refreshListenable: GoRouterRefreshStream(sl<AuthCubit>().stream),
  redirect: (context, state) {
    final status = sl<AuthCubit>().state.status;
    final loc = state.matchedLocation;
    final onSplash = loc == '/';
    final onAuthPage = loc == '/login' || loc == '/signup';

    // Still resolving the stored token → stay on splash.
    if (status == AuthStatus.unknown) return onSplash ? null : '/';

    final loggedIn = status == AuthStatus.authenticated;
    if (!loggedIn) return onAuthPage ? null : '/login';

    // Authenticated but on splash/auth pages → go home.
    if (onSplash || onAuthPage) return '/contacts';
    return null;
  },
  routes: [
    GoRoute(name: RoutesNames.splash, path: '/', builder: (_, _) => const SplashPage()),
    GoRoute(name: RoutesNames.login, path: '/login', builder: (_, _) => const LoginPage()),
    GoRoute(name: RoutesNames.signup, path: '/signup', builder: (_, _) => const SignupPage()),
    GoRoute(name: RoutesNames.settings, path: '/settings', builder: (_, _) => const SettingsPage()),
    GoRoute(
      name: RoutesNames.contacts,
      path: '/contacts',
      builder: (_, _) => const ContactsPage(),
      routes: [
        GoRoute(
          name: RoutesNames.addContact,
          path: 'add',
          builder: (_, _) => const AddContactPage(),
        ),
        GoRoute(
          name: RoutesNames.importContacts,
          path: 'import-contacts',
          builder: (_, _) => const ImportContactsPage(),
        ),
        GoRoute(
          name: RoutesNames.contactDetail,
          path: ':contactId',
          builder: (_, state) {
            final id = int.tryParse(state.pathParameters['contactId'] ?? '') ?? 0;
            final extra = state.extra;
            return ContactDetailPage(contactId: id, contact: extra is Contact ? extra : null);
          },
          routes: [
            GoRoute(
              name: RoutesNames.editContact,
              path: 'edit',
              builder: (_, state) {
                final extra = state.extra;
                return AddContactPage(existing: extra is Contact ? extra : null);
              },
            ),
            GoRoute(
              name: RoutesNames.ledgerView,
              path: 'ledgers/:ledgerId',
              builder: (_, state) {
                final id = int.tryParse(state.pathParameters['ledgerId'] ?? '') ?? 0;
                final extra = state.extra is Map ? state.extra as Map : const {};
                return LedgerViewPage(
                  ledgerId: id,
                  currency: extra['currency']?.toString() ?? 'USD',
                  title: extra['title'] as String?,
                );
              },
            ),
            GoRoute(
              name: RoutesNames.transactionForm,
              path: 'tx',
              builder: (_, state) {
                final extra = state.extra is Map ? state.extra as Map : const {};
                return TransactionFormPage(
                  ledgerId: (extra['ledgerId'] as num?)?.toInt(),
                  ledgerCurrency: extra['currency']?.toString(),
                  existing: extra['existing'] as Transaction?,
                );
              },
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      name: RoutesNames.allTransactions,
      path: '/transactions',
      builder: (_, _) => const AllTransactionsPage(),
      routes: [
        GoRoute(
          name: RoutesNames.globalTransactionForm,
          path: 'entry',
          builder: (_, state) {
            final extra = state.extra is Map ? state.extra as Map : const {};
            // No ledger/contact → a personal entry (add or edit).
            return TransactionFormPage(existing: extra['existing'] as Transaction?);
          },
        ),
      ],
    ),
  ],
);

/// Bridges a Bloc/Cubit stream to a [Listenable] so GoRouter re-evaluates
/// redirects when the auth state changes.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _sub = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
