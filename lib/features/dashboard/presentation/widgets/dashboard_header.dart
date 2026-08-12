import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/routes/routes_names.dart';
import '../bloc/dashboard_cubit.dart';
import '../bloc/dashboard_state.dart';
import 'overview_dialog.dart';
import 'overview_pager.dart';

/// The dashboard at the top of Home: one card of balance rings per currency the
/// user holds (swipe between them).
///
/// Two separate taps, each with its own affordance: the title row's
/// "All transactions ›" opens the global feed, while tapping the rings — which
/// are necessarily small up here — opens [OverviewDialog] at a readable size.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final o = state.overview;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              InkWell(
                onTap: () => context.pushNamed(RoutesNames.allTransactions),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      Text(context.tr(TranslationKeys.overview), style: context.text.titleSmall),
                      const Spacer(),
                      Text(context.tr(TranslationKeys.allTransactions),
                          style: context.text.bodySmall?.copyWith(color: context.colors.primary)),
                      Icon(Icons.chevron_right, size: 18, color: context.colors.primary),
                    ],
                  ),
                ),
              ),
              if (o == null)
                const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))
              else
                InkWell(
                  onTap: () => OverviewDialog.show(context, o),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: OverviewPager(overview: o),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
