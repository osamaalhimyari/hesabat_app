import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '../../domain/entities/statement.dart';
import '../bloc/statements_cubit.dart';
import 'year_switcher.dart';

/// Settings section for yearly statements: the archived years (the latest one
/// can be reopened) and the action that closes the current year.
class YearsSection extends StatelessWidget {
  const YearsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StatementsCubit, StatementsState>(
      builder: (context, state) {
        return Column(
          children: [
            ListTile(
              leading: const Icon(Icons.event_available_outlined),
              title: Text(context.tr(TranslationKeys.currentYear)),
              subtitle: Text(yearRangeLabel(state.currentStart, null)),
            ),
            for (var i = 0; i < state.statements.length; i++)
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(state.statements[i].name),
                subtitle: Text(yearRangeLabel(state.statements[i].startsOn, state.statements[i].endsOn)),
                // Only the most recent year can be reopened (the list is newest first).
                trailing: i == 0
                    ? TextButton(
                        onPressed: state.busy ? null : () => _reopen(context, state.statements[i]),
                        child: Text(context.tr(TranslationKeys.reopenYear)),
                      )
                    : null,
              ),
            ListTile(
              leading: Icon(Icons.archive_outlined, color: context.colors.primary),
              title: Text(
                context.tr(TranslationKeys.startNewYear),
                style: context.text.bodyLarge?.copyWith(color: context.colors.primary),
              ),
              subtitle: Text(context.tr(TranslationKeys.startNewYearNote)),
              trailing: state.busy
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : null,
              onTap: state.busy ? null : () => _close(context, state),
            ),
          ],
        );
      },
    );
  }

  Future<void> _close(BuildContext context, StatementsState state) async {
    final result = await showDialog<_CloseRequest>(
      context: context,
      builder: (_) => _CloseYearDialog(currentStart: state.currentStart),
    );
    if (result == null || !context.mounted) return;
    final error = await context.read<StatementsCubit>().closeYear(
          name: result.name,
          endsOn: DateFormat('yyyy-MM-dd').format(result.endsOn),
        );
    if (!context.mounted) return;
    context.showSnack(context.tr(error ?? TranslationKeys.yearClosed));
  }

  Future<void> _reopen(BuildContext context, Statement statement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Text('${dctx.tr(TranslationKeys.reopenYear)}: ${statement.name}'),
        content: Text(dctx.tr(TranslationKeys.reopenYearConfirm)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dctx, false),
            child: Text(dctx.tr(TranslationKeys.cancel)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dctx, true),
            child: Text(dctx.tr(TranslationKeys.reopenYear)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final error = await context.read<StatementsCubit>().reopen(statement.id);
    if (!context.mounted) return;
    if (error != null) context.showSnack(context.tr(error));
  }
}

class _CloseRequest {
  const _CloseRequest(this.name, this.endsOn);
  final String name;
  final DateTime endsOn;
}

/// Asks for the year's name and its last day, both prefilled.
class _CloseYearDialog extends StatefulWidget {
  const _CloseYearDialog({this.currentStart});

  /// First day of the year being closed (null when it is the first one).
  final DateTime? currentStart;

  @override
  State<_CloseYearDialog> createState() => _CloseYearDialogState();
}

class _CloseYearDialogState extends State<_CloseYearDialog> {
  late DateTime _endsOn;
  late final TextEditingController _name;

  /// Until the user types a name, it follows the chosen date's year.
  bool _nameEdited = false;

  @override
  void initState() {
    super.initState();
    _endsOn = _defaultEnd();
    _name = TextEditingController(text: '${_endsOn.year}');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// In the first half of a year people are closing LAST year, so default to
  /// its 31 December. Later on, default to YESTERDAY: the last day belongs to
  /// the archived year, so ending it today would lock today and the very next
  /// entry would be refused. With yesterday, the new year starts today.
  DateTime _defaultEnd() {
    final today = _today;
    final lastDec31 = DateTime(today.year - 1, 12, 31);
    final start = widget.currentStart;
    final lastYearStillOpen = start == null || !lastDec31.isBefore(start);
    if (today.month <= 6 && lastYearStillOpen) return lastDec31;
    final yesterday = today.subtract(const Duration(days: 1));
    // The open year started today (a year was closed yesterday): only today
    // is left to pick.
    return (start != null && yesterday.isBefore(start)) ? today : yesterday;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endsOn,
      firstDate: widget.currentStart ?? DateTime(2000),
      lastDate: _today,
    );
    if (picked == null) return;
    setState(() {
      _endsOn = picked;
      if (!_nameEdited) _name.text = '${picked.year}';
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr(TranslationKeys.startNewYear)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr(TranslationKeys.startNewYearNote), style: context.text.bodySmall),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              maxLength: 64,
              onChanged: (_) => _nameEdited = true,
              decoration: InputDecoration(labelText: context.tr(TranslationKeys.yearName)),
            ),
            const SizedBox(height: 4),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: context.tr(TranslationKeys.yearLastDay),
                  suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                ),
                child: Text(DateFormat.yMMMd().format(_endsOn)),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr(TranslationKeys.cancel)),
        ),
        FilledButton(
          onPressed: () {
            final name = _name.text.trim();
            Navigator.pop(context, _CloseRequest(name.isEmpty ? '${_endsOn.year}' : name, _endsOn));
          },
          child: Text(context.tr(TranslationKeys.archiveYear)),
        ),
      ],
    );
  }
}
