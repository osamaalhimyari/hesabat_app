import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/core/utils/money_formatter.dart';
import '/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import '/features/dashboard/presentation/bloc/dashboard_state.dart';
import '/features/dashboard/presentation/widgets/stat_circle.dart';
import '/injections/injection.dart';
import '/routes/routes_names.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_type.dart';
import '../bloc/transactions_feed/transactions_feed_cubit.dart';
import '../bloc/transactions_feed/transactions_feed_state.dart';

/// The global feed — every transaction across all contacts + personal, newest
/// first, under an overall-balance header. Reached by tapping the dashboard.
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

class _AllTransactionsView extends StatelessWidget {
  const _AllTransactionsView();

  Future<void> _refresh(BuildContext context) async {
    await Future.wait([
      context.read<TransactionsFeedCubit>().refresh(),
      context.read<DashboardCubit>().refresh(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(TranslationKeys.allTransactions))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final ok = await context.pushNamed(RoutesNames.globalTransactionForm);
          if (ok == true && context.mounted) await _refresh(context);
        },
        icon: const Icon(Icons.add),
        label: Text(context.tr(TranslationKeys.addEntry)),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: Column(
          children: [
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
                      onAction: () => _refresh(context),
                    );
                  }
                  if (state.transactions.isEmpty) {
                    return _Message(text: context.tr(TranslationKeys.noEntries));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: state.transactions.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, indent: 16),
                    itemBuilder: (_, i) => _FeedRow(
                      tx: state.transactions[i],
                      onTap: () => _openRow(context, state.transactions[i]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openRow(BuildContext context, Transaction tx) async {
    if (tx.isPersonal) {
      final ok = await context.pushNamed(RoutesNames.globalTransactionForm, extra: {'existing': tx});
      if (ok == true && context.mounted) await _refresh(context);
    } else if (tx.contactId != null) {
      await context.pushNamed(
        RoutesNames.contactDetail,
        pathParameters: {'contactId': '${tx.contactId}'},
      );
      if (context.mounted) await _refresh(context);
    }
  }
}

class _OverviewHeader extends StatelessWidget {
  const _OverviewHeader();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final o = state.overview;
        final currency = o?.currency ?? '';
        String fmt(int minor) => currency.isEmpty
            ? MoneyFormatter.format(minor, 'USD')
            : MoneyFormatter.formatWithCurrency(minor, currency);
        final cash = o?.cashMinor ?? 0;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              StatCircle(
                label: context.tr(TranslationKeys.myMoney),
                value: fmt(cash),
                color: cash < 0 ? context.colors.error : context.semantic.info,
              ),
              StatCircle(
                label: context.tr(TranslationKeys.toReceive),
                value: fmt(o?.toReceiveMinor ?? 0),
                color: context.semantic.success,
              ),
              StatCircle(
                label: context.tr(TranslationKeys.toPay),
                value: fmt(o?.toPayMinor ?? 0),
                color: context.colors.error,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FeedRow extends StatelessWidget {
  const _FeedRow({required this.tx, this.onTap});

  final Transaction tx;
  final VoidCallback? onTap;

  /// Money-in (green +) vs money-out (red −). Personal entries use the cash
  /// convention (receipt in, expense out); debt entries follow the ledger.
  bool get _inflow => tx.isPersonal ? tx.type == TxType.receipt : tx.type.isInflow;

  @override
  Widget build(BuildContext context) {
    final color = switch (tx.type) {
      TxType.lend => context.semantic.success,
      TxType.borrow => context.colors.error,
      TxType.receipt => context.semantic.info,
      TxType.expense => context.semantic.warning,
    };
    final amountColor = _inflow ? context.semantic.success : context.colors.error;
    final who = tx.contactName ?? context.tr(TranslationKeys.personal);

    return ListTile(
      onTap: onTap,
      leading: Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      title: Text(who, style: context.text.bodyLarge),
      subtitle: Text(
        '${context.tr(tx.type.labelKey)} · ${DateFormat.yMMMd().format(tx.occurredAt)}',
        style: context.text.bodySmall,
      ),
      trailing: Text(
        '${_inflow ? '+' : '−'}${MoneyFormatter.formatWithCurrency(tx.amountMinor, tx.currency)}',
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
