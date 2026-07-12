import 'package:flutter/material.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/core/utils/money_formatter.dart';
import '../../domain/entities/overview.dart';
import 'stat_circle.dart';

/// One currency's dashboard figures as four progress rings in a 2×2 grid:
/// My money · Owed to me · I owe · Net worth. Each ring's fill shows its share
/// of the currency's total money movement.
class OverviewCard extends StatelessWidget {
  const OverviewCard({super.key, required this.overview, required this.currency});

  final Overview overview;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final cash = overview.cashFor(currency);
    final receive = overview.toReceiveFor(currency);
    final pay = overview.toPayFor(currency);
    final net = overview.netWorthFor(currency);
    final total = cash.abs() + receive + pay;
    double frac(int v) => total == 0 ? 0.0 : v.abs() / total;
    String fmt(int m) => MoneyFormatter.formatWithCurrency(m, currency);
    final netColor = net < 0
        ? context.colors.error
        : net == 0
            ? context.colors.onSurface
            : context.semantic.success;

    final rings = <Widget>[
      StatCircle(
        label: context.tr(TranslationKeys.myMoney),
        value: fmt(cash),
        color: cash < 0 ? context.colors.error : context.semantic.info,
        fraction: frac(cash),
      ),
      StatCircle(
        label: context.tr(TranslationKeys.toReceive),
        value: fmt(receive),
        color: context.semantic.success,
        fraction: frac(receive),
      ),
      StatCircle(
        label: context.tr(TranslationKeys.toPay),
        value: fmt(pay),
        color: context.colors.error,
        fraction: frac(pay),
      ),
      StatCircle(
        label: context.tr(TranslationKeys.netWorth),
        value: fmt(net),
        color: netColor,
        fraction: frac(net),
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [rings[0], rings[1]],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [rings[2], rings[3]],
        ),
      ],
    );
  }
}
