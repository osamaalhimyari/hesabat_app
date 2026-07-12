import 'package:flutter/material.dart';

import '/core/extensions/context_extensions.dart';
import '../../domain/entities/overview.dart';
import 'overview_card.dart';

/// A swipeable pager of [OverviewCard]s — one page per currency, with dots when
/// there's more than one. Shared by the Home header and the global feed.
class OverviewPager extends StatefulWidget {
  const OverviewPager({super.key, required this.overview});

  final Overview overview;

  @override
  State<OverviewPager> createState() => _OverviewPagerState();
}

class _OverviewPagerState extends State<OverviewPager> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currencies = widget.overview.currencies.isEmpty
        ? [widget.overview.defaultCurrency]
        : widget.overview.currencies;

    return Column(
      children: [
        SizedBox(
          height: 120,
          child: PageView(
            controller: _controller,
            onPageChanged: (i) => setState(() => _page = i),
            children: [
              for (final c in currencies) OverviewCard(overview: widget.overview, currency: c),
            ],
          ),
        ),
        if (currencies.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < currencies.length; i++)
                Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == _page
                        ? context.colors.primary
                        : context.colors.primary.withValues(alpha: 0.25),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
