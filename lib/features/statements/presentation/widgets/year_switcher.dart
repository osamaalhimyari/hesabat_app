import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/core/statements/statement_scope.dart';
import '../../domain/entities/statement.dart';
import '../bloc/statements_cubit.dart';

/// "1 Jan 2026 – 31 Dec 2026"; an open side reads as "…".
String yearRangeLabel(DateTime? from, DateTime? to) {
  final fmt = DateFormat.yMMMd();
  return '${from == null ? '…' : fmt.format(from)} – ${to == null ? '…' : fmt.format(to)}';
}

/// The name of the year on screen (current / all / an archived year's name).
String yearSelectionLabel(BuildContext context, StatementsState state) {
  if (state.selection == StatementScope.all) return context.tr(TranslationKeys.allYears);
  return state.selected?.name ?? context.tr(TranslationKeys.currentYear);
}

/// App-bar button that switches between the current year, the archived years
/// and "all years". Renders nothing until a year has been closed, so a user
/// who never archives sees no extra control.
class YearSwitcherButton extends StatelessWidget {
  const YearSwitcherButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StatementsCubit, StatementsState>(
      builder: (context, state) {
        if (!state.hasYears) return const SizedBox.shrink();
        return TextButton.icon(
          onPressed: () => _pick(context, state),
          icon: const Icon(Icons.calendar_month_outlined, size: 18),
          label: Text(yearSelectionLabel(context, state)),
        );
      },
    );
  }

  Future<void> _pick(BuildContext context, StatementsState state) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            _option(
              sheetCtx,
              state,
              value: StatementScope.current,
              title: sheetCtx.tr(TranslationKeys.currentYear),
              subtitle: yearRangeLabel(state.currentStart, null),
            ),
            for (final Statement s in state.statements)
              _option(
                sheetCtx,
                state,
                value: '${s.id}',
                title: s.name,
                subtitle: yearRangeLabel(s.startsOn, s.endsOn),
              ),
            const Divider(height: 1),
            _option(
              sheetCtx,
              state,
              value: StatementScope.all,
              title: sheetCtx.tr(TranslationKeys.allYears),
              subtitle: sheetCtx.tr(TranslationKeys.allYearsNote),
            ),
          ],
        ),
      ),
    );
    if (picked != null && context.mounted) context.read<StatementsCubit>().select(picked);
  }

  Widget _option(
    BuildContext context,
    StatementsState state, {
    required String value,
    required String title,
    required String subtitle,
  }) {
    return ListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: state.selection == value ? Icon(Icons.check, color: context.colors.primary) : null,
      onTap: () => Navigator.pop(context, value),
    );
  }
}

/// A slim strip shown while an archived year is on screen: says it is
/// view-only and offers the way back to the current year.
class ArchivedYearBanner extends StatelessWidget {
  const ArchivedYearBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StatementsCubit, StatementsState>(
      builder: (context, state) {
        if (!state.isArchived) return const SizedBox.shrink();
        return Material(
          color: context.colors.secondaryContainer,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 4),
            child: Row(
              children: [
                Icon(Icons.lock_outline, size: 16, color: context.colors.onSecondaryContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${state.selected?.name ?? ''} · ${context.tr(TranslationKeys.archivedYearViewOnly)}',
                    style: context.text.bodySmall?.copyWith(color: context.colors.onSecondaryContainer),
                  ),
                ),
                TextButton(
                  onPressed: () => context.read<StatementsCubit>().select(StatementScope.current),
                  child: Text(context.tr(TranslationKeys.backToCurrentYear)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
