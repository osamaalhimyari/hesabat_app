import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/features/contacts/domain/entities/contact.dart';
import '/features/contacts/domain/usecases/get_contacts_usecase.dart';
import '/injections/injection.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/usecases/save_transaction_usecase.dart';
import '../bloc/transaction_form/transaction_form_cubit.dart';
import '../bloc/transaction_form/transaction_form_state.dart';

/// Add/edit a transaction. Three contexts:
///   - [ledgerId] set   → an entry on a contact's ledger (contact-detail flow).
///   - no ledger        → a PERSONAL cash entry (receipt/expense), with an
///                        optional "settle a person's debt" toggle.
///   - [existing] set   → edit (type/amount/date/note only).
class TransactionFormPage extends StatelessWidget {
  const TransactionFormPage({super.key, this.ledgerId, this.existing});

  final int? ledgerId;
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
  const _TransactionFormView({this.ledgerId, this.existing});

  final int? ledgerId;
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

  bool _settleDebt = false;
  int? _selectedContactId;
  String? _selectedContactName;

  static final _amountRegex = RegExp(r'^\d{1,12}(\.\d{1,4})?$');

  bool get _isEdit => widget.existing != null;

  /// Whether the entry is bound to a specific ledger (contact-detail context).
  bool get _hasPresetLedger => widget.ledgerId != null;

  /// In the personal context only receipt/expense make sense (lend/borrow are
  /// debts and need a person via the contact-detail flow).
  List<TxType> get _availableTypes =>
      _hasPresetLedger ? TxType.values : const [TxType.receipt, TxType.expense];

  /// The settle toggle only appears when creating a personal receipt/expense.
  bool get _canSettle => !_hasPresetLedger && !_isEdit;

  /// True when this entry moves a person's debt rather than the cash wallet.
  bool get _isDebtEntry => _hasPresetLedger || _settleDebt;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? (_hasPresetLedger ? TxType.lend : TxType.receipt);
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

  Future<void> _pickPerson() async {
    final res = await sl<GetContactsUseCase>()(const GetContactsParams());
    if (!mounted) return;
    final contacts = res.fold((_) => const <Contact>[], (c) => c);
    if (contacts.isEmpty) {
      context.showSnack(context.tr(TranslationKeys.noContacts));
      return;
    }
    final picked = await showModalBottomSheet<Contact>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: ListView.separated(
          shrinkWrap: true,
          itemCount: contacts.length,
          separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
          itemBuilder: (_, i) {
            final c = contacts[i];
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: context.colors.primary.withValues(alpha: 0.14),
                child: Text(c.name.characters.take(1).toString().toUpperCase()),
              ),
              title: Text(c.name),
              subtitle: c.phone == null ? null : Text(c.phone!),
              onTap: () => Navigator.pop(context, c),
            );
          },
        ),
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedContactId = picked.id;
        _selectedContactName = picked.name;
      });
    }
  }

  String _noteKeyForType(TxType t) {
    switch (t) {
      case TxType.lend:
        return TranslationKeys.lendNote;
      case TxType.borrow:
        return TranslationKeys.borrowNote;
      case TxType.receipt:
        return _isDebtEntry ? TranslationKeys.receiptNoteSettle : TranslationKeys.receiptNote;
      case TxType.expense:
        return _isDebtEntry ? TranslationKeys.expenseNoteSettle : TranslationKeys.expenseNote;
    }
  }

  Color _colorForType(TxType t) => switch (t) {
        TxType.lend => context.semantic.success,
        TxType.borrow => context.colors.error,
        TxType.receipt => context.semantic.info,
        TxType.expense => context.semantic.warning,
      };

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final settling = _canSettle && _settleDebt;
    if (settling && _selectedContactId == null) {
      context.showSnack(context.tr(TranslationKeys.selectPerson));
      return;
    }

    context.read<TransactionFormCubit>().submit(
          SaveTransactionParams(
            id: widget.existing?.id,
            ledgerId: widget.ledgerId,
            contactId: settling ? _selectedContactId : null,
            type: _type,
            amount: _amount.text.trim(),
            occurredAt: DateFormat('yyyy-MM-dd').format(_date),
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit ? TranslationKeys.editTransaction : TranslationKeys.addTransaction;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(title))),
      body: SafeArea(
        child: BlocListener<TransactionFormCubit, TxFormState>(
          listenWhen: (p, c) => p.status != c.status,
          listener: (context, state) {
            if (state.status == TxFormStatus.success) {
              context.pop(true);
            } else if (state.status == TxFormStatus.failure) {
              context.showSnack(context.tr(state.errorKey ?? TranslationKeys.errorUnknown));
            }
          },
          child: Form(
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
                    for (final t in _availableTypes)
                      ChoiceChip(
                        label: Text(context.tr(t.labelKey)),
                        selected: _type == t,
                        onSelected: (_) => setState(() => _type = t),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _NoteCard(text: context.tr(_noteKeyForType(_type)), color: _colorForType(_type)),
                if (_canSettle) ...[
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _settleDebt,
                    onChanged: (v) => setState(() => _settleDebt = v),
                    title: Text(context.tr(TranslationKeys.settleDebt)),
                    subtitle: Text(context.tr(TranslationKeys.settleDebtHint)),
                  ),
                  if (_settleDebt)
                    InkWell(
                      onTap: _pickPerson,
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: context.tr(TranslationKeys.selectPerson),
                          suffixIcon: const Icon(Icons.person_outline),
                        ),
                        child: Text(_selectedContactName ?? '—'),
                      ),
                    ),
                ],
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
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
      // Pinned save action — never scrolls away or hides behind the keyboard.
      bottomNavigationBar: BlocBuilder<TransactionFormCubit, TxFormState>(
        buildWhen: (p, c) => p.submitting != c.submitting,
        builder: (context, state) {
          return SafeArea(
            minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: state.submitting ? null : _submit,
                child: state.submitting
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(context.tr(TranslationKeys.save)),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// An explanatory card under the type picker describing the selected type.
class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: context.text.bodySmall?.copyWith(color: context.colors.onSurface)),
          ),
        ],
      ),
    );
  }
}
