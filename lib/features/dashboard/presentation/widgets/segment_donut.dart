import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '/core/extensions/context_extensions.dart';
import '/core/utils/money_formatter.dart';

/// One figure in a [SegmentDonut]: a colored name with an amount. [inRing]
/// figures also contribute a proportional arc to the donut.
class DonutRow {
  const DonutRow({
    required this.label,
    required this.minor,
    required this.color,
    this.inRing = true,
    this.emphasize = false,
  });

  final String label;
  final int minor;
  final Color color;

  /// Whether this figure draws an arc in the ring (legend-only rows set false).
  final bool inRing;

  /// Renders the amount in the figure's color (e.g. the net balance line).
  final bool emphasize;
}

/// A single multi-color donut with a legend of `name · amount` beside it. The
/// ring arcs are proportional to each [DonutRow.minor] (absolute value); the
/// legend lists every row. Shared by the Home/feed overview and the account
/// header.
class SegmentDonut extends StatelessWidget {
  const SegmentDonut({
    super.key,
    required this.rows,
    required this.currency,
    this.centerText,
    this.diameter = 104,
  });

  final List<DonutRow> rows;
  final String currency;

  /// Text shown in the donut hole — defaults to the currency code.
  final String? centerText;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    final ringRows = rows.where((r) => r.inRing && r.minor != 0).toList(growable: false);
    final total = ringRows.fold<int>(0, (s, r) => s + r.minor.abs());

    final sections = total == 0
        ? [
            PieChartSectionData(
              value: 1,
              color: context.colors.outline.withValues(alpha: 0.25),
              radius: diameter * 0.13,
              showTitle: false,
            ),
          ]
        : [
            for (final r in ringRows)
              PieChartSectionData(
                value: r.minor.abs().toDouble(),
                color: r.color,
                radius: diameter * 0.13,
                showTitle: false,
              ),
          ];

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: diameter,
          height: diameter,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: total == 0 ? 0 : 2,
                  centerSpaceRadius: diameter * 0.30,
                  startDegreeOffset: -90,
                  sections: sections,
                ),
              ),
              Text(
                centerText ?? currency.toUpperCase(),
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [for (final r in rows) _LegendRow(row: r, currency: currency)],
          ),
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.row, required this.currency});

  final DonutRow row;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: row.color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              row.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.bodySmall,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            MoneyFormatter.format(row.minor, currency),
            style: context.text.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: row.emphasize ? row.color : context.colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
