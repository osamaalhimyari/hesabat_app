import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/core/utils/money_formatter.dart';
import '/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import '/features/dashboard/presentation/bloc/dashboard_state.dart';
import '/features/dashboard/presentation/widgets/overview_dialog.dart';
import '/features/dashboard/presentation/widgets/overview_pager.dart';
import '/features/statements/presentation/bloc/statements_cubit.dart';
import '/features/statements/presentation/widgets/year_switcher.dart';
import '/injections/injection.dart';
import '/routes/routes_names.dart';
import '../../domain/entities/transaction.dart';
import '../bloc/transactions_feed/transactions_feed_cubit.dart';
import '../bloc/transactions_feed/transactions_feed_state.dart';
import '../widgets/tx_type_visuals.dart';

/// The global feed — every transaction across all contacts + personal, newest
/// first, with a multi-currency overview on top and a per-currency filter.
class AllTransactionsPage extends StatelessWidget {
  const AllTransactionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<TransactionsFeedCubit>(create: (_) => sl<TransactionsFeedCubit>()..load()),
        BlocProvider<DashboardCubit>(create: (_) => sl<DashboardCubit>()..load()),
      ],
      child: const _AllTransactionsView(),
    );
  }
}

class _AllTransactionsView extends StatefulWidget {
  const _AllTransactionsView();

  @override
  State<_AllTransactionsView> createState() => _AllTransactionsViewState();
}

class _AllTransactionsViewState extends State<_AllTransactionsView> {
  String? _filter; // null = all currencies
  String? _categoryFilter; // null = all categories

  Future<void> _refresh() async {
    await Future.wait([
      context.read<TransactionsFeedCubit>().refresh(),
      context.read<DashboardCubit>().refresh(),
    ]);
  }

  /// Row tap → a sheet to edit or delete the entry (works for both personal and
  /// account/debt entries), plus a shortcut to open the person's account.
  void _openRow(Transaction tx) {
    // An archived year is view-only; the account shortcut is all that is left.
    final readOnly = context.read<StatementsCubit>().state.isArchived;
    if (readOnly && tx.contactId == null) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!readOnly) ...[
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(sheetCtx.tr(TranslationKeys.editTransaction)),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _editRow(tx);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_outline, color: sheetCtx.colors.error),
                title: Text(sheetCtx.tr(TranslationKeys.delete)),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _confirmDelete(tx);
                },
              ),
            ],
            if (tx.contactId != null)
              ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: Text(tx.contactName ?? sheetCtx.tr(TranslationKeys.account)),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _openAccount(tx.contactId!);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _editRow(Transaction tx) async {
    final Object? ok;
    if (tx.isPersonal) {
      ok = await context.pushNamed(RoutesNames.globalTransactionForm, extra: {'existing': tx});
    } else {
      // Account/debt entry → open its ledger form (currency locked to the ledger).
      ok = await context.pushNamed(
        RoutesNames.transactionForm,
        pathParameters: {'contactId': '${tx.contactId}'},
        extra: {'ledgerId': tx.ledgerId, 'currency': tx.currency, 'existing': tx},
      );
    }
    if (ok == true && mounted) await _refresh();
  }

  Future<void> _openAccount(int contactId) async {
    await context.pushNamed(RoutesNames.contactDetail, pathParameters: {'contactId': '$contactId'});
    if (mounted) await _refresh();
  }

  Future<void> _confirmDelete(Transaction tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        content: Text(dctx.tr(TranslationKeys.deleteTransactionConfirm)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dctx, false),
            child: Text(dctx.tr(TranslationKeys.cancel)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dctx, true),
            child: Text(dctx.tr(TranslationKeys.delete)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ok = await context.read<TransactionsFeedCubit>().deleteTransaction(tx.id);
    if (!mounted) return;
    if (ok) {
      await context.read<DashboardCubit>().refresh();
    } else {
      // e.g. the entry sits in an archived year.
      final key = context.read<TransactionsFeedCubit>().state.errorKey;
      context.showSnack(context.tr(key ?? TranslationKeys.errorUnknown));
    }
  }

  @override
  Widget build(BuildContext context) {
    final readOnly = context.watch<StatementsCubit>().state.isArchived;
    return BlocListener<StatementsCubit, StatementsState>(
      // The year on screen changed (the banner's "Current year") → reload.
      listenWhen: (p, c) => p.selection != c.selection || p.currentStart != c.currentStart,
      listener: (context, _) => _refresh(),
      child: _scaffold(context, readOnly),
    );
  }

  Widget _scaffold(BuildContext context, bool readOnly) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(TranslationKeys.allTransactions))),
      floatingActionButton: readOnly
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                final ok = await context.pushNamed(RoutesNames.globalTransactionForm);
                if (ok == true && mounted) await _refresh();
              },
              icon: const Icon(Icons.add),
              label: Text(context.tr(TranslationKeys.addEntry)),
            ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: Column(
          children: [
            const ArchivedYearBanner(),
            const _OverviewHeader(),
            const Divider(height: 1),
            Expanded(
              child: BlocBuilder<TransactionsFeedCubit, TransactionsFeedState>(
                builder: (context, state) {
                  if (state.status == FeedStatus.loading && state.transactions.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state.status == FeedStatus.failure && state.transactions.isEmpty) {
                    return _Message(
                      text: context.tr(state.errorKey ?? TranslationKeys.errorUnknown),
                      actionLabel: context.tr(TranslationKeys.retry),
                      onAction: _refresh,
                    );
                  }
                  if (state.transactions.isEmpty) {
                    return _Message(text: context.tr(TranslationKeys.noEntries));
                  }

                  final currencies = (state.transactions.map((t) => t.currency).toSet().toList()..sort());
                  final categories = (state.transactions
                      .map((t) => t.categoryName)
                      .whereType<String>()
                      .where((c) => c.isNotEmpty)
                      .toSet()
                      .toList()
                    ..sort());
                  // Filters compose: currency AND category.
                  final shown = state.transactions.where((t) {
                    if (_filter != null && t.currency != _filter) return false;
                    if (_categoryFilter != null && t.categoryName != _categoryFilter) return false;
                    return true;
                  }).toList(growable: false);

                  return Column(
                    children: [
                      if (currencies.length > 1) _CurrencyFilter(
                        currencies: currencies,
                        selected: _filter,
                        onSelect: (c) => setState(() => _filter = c),
                      ),
                      if (categories.isNotEmpty) _CategoryFilter(
                        categories: categories,
                        selected: _categoryFilter,
                        onSelect: (c) => setState(() => _categoryFilter = c),
                      ),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.only(bottom: 96),
                          itemCount: shown.length,
                          separatorBuilder: (_, _) => const Divider(height: 1, indent: 16),
                          itemBuilder: (_, i) => _FeedRow(tx: shown[i], onTap: () => _openRow(shown[i])),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewHeader extends StatelessWidget {
  const _OverviewHeader();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final o = state.overview;
        if (o == null) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: SizedBox(height: 120, child: Center(child: CircularProgressIndicator())),
          );
        }
        // Same gesture as on Home: tap the rings for the full-size breakdown.
        return InkWell(
          onTap: () => OverviewDialog.show(context, o),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: OverviewPager(overview: o),
          ),
        );
      },
    );
  }
}

class _CurrencyFilter extends StatelessWidget {
  const _CurrencyFilter({required this.currencies, required this.selected, required this.onSelect});

  final List<String> currencies;
  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(context.tr(TranslationKeys.allCurrencies)),
              selected: selected == null,
              onSelected: (_) => onSelect(null),
            ),
          ),
          for (final c in currencies)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(c),
                selected: selected == c,
                onSelected: (_) => onSelect(c),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryFilter extends StatelessWidget {
  const _CategoryFilter({required this.categories, required this.selected, required this.onSelect});

  final List<String> categories;
  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(context.tr(TranslationKeys.allCurrencies)),
              selected: selected == null,
              onSelected: (_) => onSelect(null),
            ),
          ),
          for (final c in categories)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(c),
                selected: selected == c,
                onSelected: (_) => onSelect(c),
              ),
            ),
        ],
      ),
    );
  }
}

class _FeedRow extends StatelessWidget {
  const _FeedRow({required this.tx, this.onTap});

  final Transaction tx;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Sign follows the money flow (cash, or held for hold_spend); for a due,
    // which moves no money, it follows the debt direction instead.
    // In my favour is +green, against me is −red.
    final inflow = tx.type.displaySign > 0;
    final amountColor = inflow ? context.semantic.success : context.colors.error;
    final who = tx.contactName ?? context.tr(TranslationKeys.personal);
    final category = tx.categoryName;
    final subtitle = [
      context.tr(tx.type.labelKey),
      if (category != null && category.isNotEmpty) category,
      DateFormat.yMMMd().format(tx.occurredAt),
    ].join(' · ');

    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: txTypeColor(context, tx.type), shape: BoxShape.circle),
      ),
      title: Text(who, style: context.text.bodyLarge),
      subtitle: Text(subtitle, style: context.text.bodySmall),
      trailing: Text(
        '${inflow ? '+' : '−'}${MoneyFormatter.formatWithCurrency(tx.amountMinor, tx.currency)}',
        style: context.text.bodyMedium?.copyWith(color: amountColor, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final Future<void> Function()? onAction;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Icon(Icons.receipt_long_outlined, size: 48, color: context.colors.outline),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(text, textAlign: TextAlign.center, style: context.text.bodyMedium),
        ),
        if (actionLabel != null) ...[
          const SizedBox(height: 16),
          Center(child: OutlinedButton(onPressed: onAction, child: Text(actionLabel!))),
        ],
      ],
    );
  }
}
