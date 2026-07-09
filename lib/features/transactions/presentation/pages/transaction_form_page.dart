import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/injections/injection.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/usecases/save_transaction_usecase.dart';
import '../bloc/transaction_form/transaction_form_cubit.dart';
import '../bloc/transaction_form/transaction_form_state.dart';

class TransactionFormPage extends StatelessWidget {
  const TransactionFormPage({super.key, required this.ledgerId, this.existing});

  final int ledgerId;
  final Transaction? existing;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TransactionFormCubit>(
      create: (_) => sl<TransactionFormCubit>(),
      child: _TransactionFormView(ledgerId: ledgerId, existing: existing),
    );
  }
}

class _TransactionFormView extends StatefulWidget {
  const _TransactionFormView({required this.ledgerId, this.existing});

  final int ledgerId;
  final Transaction? existing;

  @override
  State<_TransactionFormView> createState() => _TransactionFormViewState();
}

class _TransactionFormViewState extends State<_TransactionFormView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late TxType _type;
  late DateTime _date;

  static final _amountRegex = RegExp(r'^\d{1,12}(\.\d{1,4})?$');

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? TxType.lend;
    _date = e?.occurredAt ?? DateTime.now();
    _amount = TextEditingController(text: e?.amountDisplay ?? '');
    _note = TextEditingController(text: e?.note ?? '');
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() ?? false) {
      context.read<TransactionFormCubit>().submit(
        SaveTransactionParams(
          id: widget.existing?.id,
          ledgerId: widget.ledgerId,
          type: _type,
          amount: _amount.text.trim(),
          occurredAt: DateFormat('yyyy-MM-dd').format(_date),
          note: _note.text.trim().isEmpty ? null : _note.text.trim(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit ? TranslationKeys.editTransaction : TranslationKeys.addTransaction;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(title))),
      body: SafeArea(
        child: BlocConsumer<TransactionFormCubit, TxFormState>(
          listenWhen: (p, c) => p.status != c.status,
          listener: (context, state) {
            if (state.status == TxFormStatus.success) {
              context.pop(true);
            } else if (state.status == TxFormStatus.failure) {
              context.showSnack(context.tr(state.errorKey ?? TranslationKeys.errorUnknown));
            }
          },
          builder: (context, state) {
            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  const SizedBox(height: 16),
                  Text(context.tr(TranslationKeys.transactionType), style: context.text.labelMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in TxType.values)
                        ChoiceChip(
                          label: Text(context.tr(t.labelKey)),
                          selected: _type == t,
                          onSelected: (_) => setState(() => _type = t),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: context.tr(TranslationKeys.amount)),
                    validator: (v) {
                      final value = v?.trim() ?? '';
                      if (value.isEmpty || !_amountRegex.hasMatch(value) || double.tryParse(value) == 0) {
                        return context.tr(TranslationKeys.amountPositive);
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: InputDecoration(labelText: context.tr(TranslationKeys.date)),
                      child: Text(DateFormat.yMMMd().format(_date)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _note,
                    maxLines: 2,
                    decoration: InputDecoration(labelText: context.tr(TranslationKeys.note)),
                  ),
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: state.submitting ? null : _submit,
                    child: state.submitting
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(context.tr(TranslationKeys.save)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
