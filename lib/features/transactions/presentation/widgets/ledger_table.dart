import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/core/utils/money_formatter.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_type.dart';

/// The ledger rendered as a table: Date · Type · Amount (signed, colored) ·
/// running Balance, with a sticky totals footer. Rows are tappable to edit.
class LedgerTable extends StatelessWidget {
  const LedgerTable({
    super.key,
    required this.transactions,
    required this.currency,
    this.onRowTap,
  });

  final List<Transaction> transactions;
  final String currency;
  final void Function(Transaction tx)? onRowTap;

  @override
  Widget build(BuildContext context) {
    // Running balance + totals (transactions arrive chronological ascending).
    var running = 0;
    var totalIn = 0;
    var totalOut = 0;
    final rows = <_RowData>[];
    for (final t in transactions) {
      running += t.signedMinor;
      if (t.type.isInflow) {
        totalIn += t.amountMinor;
      } else {
        totalOut += t.amountMinor;
      }
      rows.add(_RowData(t, running));
    }

    return Column(
      children: [
        const _HeaderRow(),
        const Divider(height: 1),
        Expanded(
          child: transactions.isEmpty
              ? _Empty()
              : ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) => _EntryRow(row: rows[i], currency: currency, onTap: onRowTap),
                ),
        ),
        const Divider(height: 1),
        _TotalsFooter(totalIn: totalIn, totalOut: totalOut, net: running, currency: currency),
      ],
    );
  }
}

class _RowData {
  const _RowData(this.tx, this.balanceMinor);
  final Transaction tx;
  final int balanceMinor;
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final style = context.text.labelMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(context.tr(TranslationKeys.colDate), style: style)),
          Expanded(flex: 3, child: Text(context.tr(TranslationKeys.colType), style: style)),
          Expanded(flex: 3, child: Text(context.tr(TranslationKeys.amount), style: style, textAlign: TextAlign.end)),
          Expanded(flex: 3, child: Text(context.tr(TranslationKeys.colBalance), style: style, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.row, required this.currency, this.onTap});

  final _RowData row;
  final String currency;
  final void Function(Transaction tx)? onTap;

  @override
  Widget build(BuildContext context) {
    final tx = row.tx;
    final inflow = tx.type.isInflow;
    final amountColor = inflow ? context.semantic.success : context.colors.error;
    final balanceColor = row.balanceMinor > 0
        ? context.semantic.success
        : row.balanceMinor < 0
            ? context.colors.error
            : context.colors.onSurface;

    return InkWell(
      onTap: onTap == null ? null : () => onTap!(tx),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(flex: 3, child: Text(DateFormat.MMMd().format(tx.occurredAt), style: context.text.bodySmall)),
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  _TypeDot(type: tx.type),
                  const SizedBox(width: 6),
                  Flexible(child: Text(context.tr(tx.type.labelKey), overflow: TextOverflow.ellipsis, style: context.text.bodyMedium)),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                '${inflow ? '+' : '−'}${MoneyFormatter.format(tx.amountMinor, tx.currency)}',
                textAlign: TextAlign.end,
                style: context.text.bodyMedium?.copyWith(color: amountColor, fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                MoneyFormatter.format(row.balanceMinor, currency),
                textAlign: TextAlign.end,
                style: context.text.bodyMedium?.copyWith(color: balanceColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeDot extends StatelessWidget {
  const _TypeDot({required this.type});
  final TxType type;

  @override
  Widget build(BuildContext context) {
    final color = switch (type) {
      TxType.lend => context.semantic.success,
      TxType.borrow => context.colors.error,
      TxType.receipt => context.semantic.info,
      TxType.expense => context.semantic.warning,
    };
    return Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
  }
}

class _TotalsFooter extends StatelessWidget {
  const _TotalsFooter({
    required this.totalIn,
    required this.totalOut,
    required this.net,
    required this.currency,
  });

  final int totalIn;
  final int totalOut;
  final int net;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final netColor = net > 0
        ? context.semantic.success
        : net < 0
            ? context.colors.error
            : context.colors.onSurface;
    return Container(
      color: context.colors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _Total(label: context.tr(TranslationKeys.totalIn), value: MoneyFormatter.format(totalIn, currency), color: context.semantic.success),
          _Total(label: context.tr(TranslationKeys.totalOut), value: MoneyFormatter.format(totalOut, currency), color: context.colors.error),
          _Total(label: context.tr(TranslationKeys.net), value: MoneyFormatter.formatWithCurrency(net, currency), color: netColor),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.bodySmall),
        const SizedBox(height: 2),
        Text(value, style: context.text.titleSmall?.copyWith(color: color)),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 100),
        Icon(Icons.receipt_long_outlined, size: 48, color: context.colors.outline),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(context.tr(TranslationKeys.noEntries), textAlign: TextAlign.center, style: context.text.bodyMedium),
        ),
      ],
    );
  }
}
