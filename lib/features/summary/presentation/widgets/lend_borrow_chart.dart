import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/core/utils/money_formatter.dart';
import '../../domain/entities/currency_summary.dart';

/// Compact donut summarizing lend vs borrow for a contact, with the net shown
/// in the center and a legend beside it.
class LendBorrowChart extends StatelessWidget {
  const LendBorrowChart({super.key, required this.summary});

  final CurrencySummary summary;

  @override
  Widget build(BuildContext context) {
    final lend = summary.lendMinor;
    final borrow = summary.borrowMinor;
    final total = lend + borrow;
    final success = context.semantic.success;
    final error = context.colors.error;
    final netColor = summary.netMinor > 0
        ? success
        : summary.netMinor < 0
            ? error
            : context.colors.onSurface;

    return Row(
      children: [
        SizedBox(
          width: 96,
          height: 96,
          child: total == 0
              ? _EmptyDonut(color: context.colors.outline)
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 30,
                        startDegreeOffset: -90,
                        sections: [
                          if (lend > 0)
                            PieChartSectionData(value: lend.toDouble(), color: success, radius: 16, showTitle: false),
                          if (borrow > 0)
                            PieChartSectionData(value: borrow.toDouble(), color: error, radius: 16, showTitle: false),
                        ],
                      ),
                    ),
                    Text(
                      MoneyFormatter.format(summary.netMinor, summary.currency),
                      style: context.text.titleSmall?.copyWith(color: netColor),
                    ),
                  ],
                ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _LegendRow(
                color: success,
                label: context.tr(TranslationKeys.lend),
                value: MoneyFormatter.formatWithCurrency(lend, summary.currency),
              ),
              const SizedBox(height: 8),
              _LegendRow(
                color: error,
                label: context.tr(TranslationKeys.borrow),
                value: MoneyFormatter.formatWithCurrency(borrow, summary.currency),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.color, required this.label, required this.value});

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(label, style: context.text.bodySmall),
        const Spacer(),
        Text(value, style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _EmptyDonut extends StatelessWidget {
  const _EmptyDonut({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 14),
        ),
      ),
    );
  }
}
