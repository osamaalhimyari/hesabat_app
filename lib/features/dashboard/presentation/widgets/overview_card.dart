import 'package:flutter/material.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '../../domain/entities/overview.dart';
import 'segment_donut.dart';

/// One currency's dashboard figures as a single multi-color donut with a legend
/// beside it: My money · Owed to me · I owe (ring arcs) plus Net worth. The
/// currency code sits in the donut hole.
class OverviewCard extends StatelessWidget {
  const OverviewCard({
    super.key,
    required this.overview,
    required this.currency,
    this.diameter,
  });

  final Overview overview;
  final String currency;

  /// Ring size; defaults to [SegmentDonut]'s compact size. The overview dialog
  /// passes a larger one.
  final double? diameter;

  @override
  Widget build(BuildContext context) {
    final cash = overview.cashFor(currency);
    final receive = overview.toReceiveFor(currency);
    final pay = overview.toPayFor(currency);
    final held = overview.heldFor(currency);
    final net = overview.netWorthFor(currency);
    final netColor = net < 0
        ? context.colors.error
        : net == 0
            ? context.colors.onSurface
            : context.semantic.success;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SegmentDonut(
        currency: currency,
        diameter: diameter ?? 104,
        rows: [
          DonutRow(
            label: context.tr(TranslationKeys.myMoney),
            minor: cash,
            color: cash < 0 ? context.colors.error : context.semantic.info,
          ),
          // My own money kept with contacts (custody/أمانة) — hidden while
          // zero so non-custody dashboards stay unchanged.
          if (held != 0)
            DonutRow(
              label: context.tr(TranslationKeys.withOthers),
              minor: held,
              color: context.colors.tertiary,
            ),
          DonutRow(
            label: context.tr(TranslationKeys.toReceive),
            minor: receive,
            color: context.semantic.success,
          ),
          DonutRow(
            label: context.tr(TranslationKeys.toPay),
            minor: pay,
            color: context.colors.error,
          ),
          // Net worth is derived, not a slice of the total — legend only.
          DonutRow(
            label: context.tr(TranslationKeys.netWorth),
            minor: net,
            color: netColor,
            inRing: false,
            emphasize: true,
          ),
        ],
      ),
    );
  }
}
