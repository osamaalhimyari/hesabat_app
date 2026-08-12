import 'package:flutter/material.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '../../domain/entities/overview.dart';
import 'overview_card.dart';

/// The dashboard figures at a readable size: a large donut per currency, all of
/// them stacked instead of hidden behind a swipe. Opened by tapping the rings on
/// Home (or on the global feed), where space only allows a small summary.
class OverviewDialog extends StatelessWidget {
  const OverviewDialog({super.key, required this.overview});

  final Overview overview;

  static Future<void> show(BuildContext context, Overview overview) => showDialog<void>(
    context: context,
    builder: (_) => OverviewDialog(overview: overview),
  );

  @override
  Widget build(BuildContext context) {
    final currencies = overview.currencies.isEmpty
        ? [overview.defaultCurrency]
        : overview.currencies;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      child: ConstrainedBox(
        // Tall enough to read, never taller than the screen — the list inside
        // scrolls once a user holds more currencies than fit.
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 20, top: 8, end: 8, bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr(TranslationKeys.overview),
                      style: context.text.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr(TranslationKeys.close),
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 16),
                itemCount: currencies.length,
                separatorBuilder: (_, _) => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, indent: 24, endIndent: 24),
                ),
                itemBuilder: (_, i) => OverviewCard(
                  overview: overview,
                  currency: currencies[i],
                  diameter: 150,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
