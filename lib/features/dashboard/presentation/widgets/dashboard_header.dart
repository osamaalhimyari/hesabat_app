import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/routes/routes_names.dart';
import '../bloc/dashboard_cubit.dart';
import '../bloc/dashboard_state.dart';
import 'overview_pager.dart';

/// The tappable dashboard at the top of Home: one card of balance rings per
/// currency the user holds (swipe between them). Tapping opens the global feed.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final o = state.overview;
        return InkWell(
          onTap: () => context.pushNamed(RoutesNames.allTransactions),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(context.tr(TranslationKeys.overview), style: context.text.titleSmall),
                    const Spacer(),
                    Text(context.tr(TranslationKeys.allTransactions),
                        style: context.text.bodySmall?.copyWith(color: context.colors.primary)),
                    Icon(Icons.chevron_right, size: 18, color: context.colors.primary),
                  ],
                ),
                const SizedBox(height: 12),
                o == null
                    ? const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))
                    : OverviewPager(overview: o),
              ],
            ),
          ),
        );
      },
    );
  }
}
