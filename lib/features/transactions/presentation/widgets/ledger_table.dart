import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/core/utils/money_formatter.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_type.dart';
import 'tx_type_visuals.dart';

/// The ledger rendered as a table: Date · Type · Amount (signed by cash flow,
/// colored) · running Balance (moves only on debt rows), with a Received/Gave/
/// Balance footer. A filter chips row narrows to a type or category; the running
/// balance recomputes over the filtered view. Rows are tappable to edit.
class LedgerTable extends StatefulWidget {
  const LedgerTable({
    super.key,
    required this.transactions,
    required this.currency,
    this.openingMinor = 0,
    this.onRowTap,
  });

  final List<Transaction> transactions;

  /// Balance carried in from earlier years. Shown as a first "Previous
  /// balance" row and used as the starting point of the running balance.
  final int openingMinor;
  final String currency;
  final void Function(Transaction tx)? onRowTap;

  @override
  State<LedgerTable> createState() => _LedgerTableState();
}

class _LedgerTableState extends State<LedgerTable> {
  /// null = all; a [TxType] filters by type; a [String] filters by category name.
  Object? _filter;

  bool _matches(Transaction t) {
    final f = _filter;
    if (f == null) return true;
    if (f is TxType) return t.type == f;
    if (f is String) return t.categoryName == f;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final currency = widget.currency;
    // A ledger is single-currency; guard against summing across currencies.
    final inCurrency = widget.transactions
        .where((t) => t.currency.toUpperCase() == currency.toUpperCase())
        .toList(growable: false);

    // Chips: the types and categories actually present in the ledger.
    final typesPresent = <TxType>[];
    for (final t in inCurrency) {
      if (!typesPresent.contains(t.type)) typesPresent.add(t.type);
    }
    final categoriesPresent = <String>[];
    for (final t in inCurrency) {
      final c = t.categoryName;
      if (c != null && c.isNotEmpty && !categoriesPresent.contains(c)) categoriesPresent.add(c);
    }

    // Running balance + totals over the FILTERED view (chronological ascending).
    // A type/category filter shows a slice, so the carried balance (which is
    // not of any one type) only applies to the unfiltered statement.
    final opening = _filter == null ? widget.openingMinor : 0;
    var running = opening;
    var received = 0;
    var gave = 0;
    final rows = <_RowData>[];
    for (final t in inCurrency) {
      if (!_matches(t)) continue;
      running += t.signedMinor; // 0 for receipt/expense — balance only moves on debt rows
      // Money-moved totals only: a due records a debt without anyone handing
      // over anything, so counting it here would invent cash that never moved.
      if (t.type.movesMoney) {
        // flowSign, not cashSign: hold_spend (cash 0) still flowed OUT of my held money.
        if (t.type.flowSign > 0) {
          received += t.amountMinor;
        } else {
          gave += t.amountMinor;
        }
      }
      rows.add(_RowData(t, running));
    }

    return Column(
      children: [
        if (typesPresent.isNotEmpty || categoriesPresent.isNotEmpty)
          _FilterBar(
            types: typesPresent,
            categories: categoriesPresent,
            selected: _filter,
            onSelect: (f) => setState(() => _filter = f),
          ),
        const _HeaderRow(),
        const Divider(height: 1),
        Expanded(
          child: rows.isEmpty && opening == 0
              ? _Empty()
              : ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: rows.length + (opening != 0 ? 1 : 0),
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    if (opening != 0) {
                      if (i == 0) return _OpeningRow(balanceMinor: opening, currency: currency);
                      i -= 1;
                    }
                    return _EntryRow(row: rows[i], currency: currency, onTap: widget.onRowTap);
                  },
                ),
        ),
        const Divider(height: 1),
        _TotalsFooter(received: received, gave: gave, net: running, currency: currency),
      ],
    );
  }
}

class _RowData {
  const _RowData(this.tx, this.balanceMinor);
  final Transaction tx;
  final int balanceMinor;
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.types,
    required this.categories,
    required this.selected,
    required this.onSelect,
  });

  final List<TxType> types;
  final List<String> categories;
  final Object? selected;
  final ValueChanged<Object?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          _chip(context, label: context.tr(TranslationKeys.allCurrencies), value: null),
          for (final t in types) _chip(context, label: context.tr(t.labelKey), value: t),
          for (final c in categories) _chip(context, label: c, value: c),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, {required String label, required Object? value}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected == value,
        onSelected: (_) => onSelect(value),
      ),
    );
  }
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
    // Amount sign/color follow the money flow (cash, or held for hold_spend);
    // for a due, which moves no money, they follow the debt direction instead.
    // In my favour is +green, against me is −red.
    final inflow = tx.type.displaySign > 0;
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
                  Flexible(
                    child: Text(
                      context.tr(tx.type.labelKey),
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyMedium,
                    ),
                  ),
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

/// First row of a yearly statement: the balance carried in from earlier years.
class _OpeningRow extends StatelessWidget {
  const _OpeningRow({required this.balanceMinor, required this.currency});

  final int balanceMinor;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final color = balanceMinor > 0 ? context.semantic.success : context.colors.error;
    return Container(
      color: context.colors.surfaceContainerHighest.withValues(alpha: 0.5),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 9,
            child: Text(
              context.tr(TranslationKeys.previousBalance),
              style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              MoneyFormatter.format(balanceMinor, currency),
              textAlign: TextAlign.end,
              style: context.text.bodyMedium?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeDot extends StatelessWidget {
  const _TypeDot({required this.type});
  final TxType type;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: txTypeColor(context, type), shape: BoxShape.circle),
    );
  }
}

class _TotalsFooter extends StatelessWidget {
  const _TotalsFooter({
    required this.received,
    required this.gave,
    required this.net,
    required this.currency,
  });

  final int received;
  final int gave;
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
          _Total(label: context.tr(TranslationKeys.received), value: MoneyFormatter.format(received, currency), color: context.semantic.success),
          _Total(label: context.tr(TranslationKeys.gave), value: MoneyFormatter.format(gave, currency), color: context.colors.error),
          _Total(label: context.tr(TranslationKeys.colBalance), value: MoneyFormatter.formatWithCurrency(net, currency), color: netColor),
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
