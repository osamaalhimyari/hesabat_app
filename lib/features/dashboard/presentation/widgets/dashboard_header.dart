import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/core/utils/money_formatter.dart';
import '/routes/routes_names.dart';
import '../bloc/dashboard_cubit.dart';
import '../bloc/dashboard_state.dart';
import 'stat_circle.dart';

/// The tappable dashboard card at the top of Home: three colored balance
/// circles (my money, to receive, to pay). Tapping opens the global feed.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final o = state.overview;
        final currency = o?.currency ?? '';
        final cash = o?.cashMinor ?? 0;
        final receive = o?.toReceiveMinor ?? 0;
        final pay = o?.toPayMinor ?? 0;

        String fmt(int minor) => currency.isEmpty
            ? MoneyFormatter.format(minor, 'USD')
            : MoneyFormatter.formatWithCurrency(minor, currency);

        return InkWell(
          onTap: () => context.pushNamed(RoutesNames.allTransactions),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(context.tr(TranslationKeys.overview), style: context.text.titleSmall),
                    const Spacer(),
                    Text(context.tr(TranslationKeys.allTransactions), style: context.text.bodySmall?.copyWith(color: context.colors.primary)),
                    Icon(Icons.chevron_right, size: 18, color: context.colors.primary),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    StatCircle(
                      label: context.tr(TranslationKeys.myMoney),
                      value: fmt(cash),
                      color: cash < 0 ? context.colors.error : context.semantic.info,
                    ),
                    StatCircle(
                      label: context.tr(TranslationKeys.toReceive),
                      value: fmt(receive),
                      color: context.semantic.success,
                    ),
                    StatCircle(
                      label: context.tr(TranslationKeys.toPay),
                      value: fmt(pay),
                      color: context.colors.error,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
