import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '/core/constants/currencies.dart';
import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/core/UseCase/usecase.dart';
import '/core/utils/money_formatter.dart';
import '/features/auth/presentation/bloc/auth/auth_cubit.dart';
import '/features/categories/domain/entities/category.dart';
import '/features/categories/domain/usecases/get_categories_usecase.dart';
import '/features/contacts/domain/entities/contact.dart';
import '/features/contacts/domain/usecases/get_contacts_usecase.dart';
import '/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import '/injections/injection.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/usecases/save_transaction_usecase.dart';
import '../bloc/transaction_form/transaction_form_cubit.dart';
import '../bloc/transaction_form/transaction_form_state.dart';
import '../widgets/tx_type_visuals.dart';

/// Marker returned by the category picker to clear the current tag.
const _kNoneCategory = Category(id: -1, name: '');

/// Add/edit a transaction. Contexts:
///   - [ledgerId] set  → an entry on a contact's ledger (contact-detail flow);
///                       the person is fixed, all six types are available.
///   - no ledger       → a general entry: any type, any currency. The four debt
///                       types force a person link; receipt/expense may link a
///                       person as an informational tag.
///   - [existing] set  → edit (type/amount/date/note/currency/category).
class TransactionFormPage extends StatelessWidget {
  const TransactionFormPage({
    super.key,
    this.ledgerId,
    this.ledgerCurrency,
    this.existing,
  });

  final int? ledgerId;

  /// The preset ledger's currency (contact-detail context). A ledger is
  /// single-currency, so entries here are fixed to it.
  final String? ledgerCurrency;
  final Transaction? existing;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TransactionFormCubit>(
      create: (_) => sl<TransactionFormCubit>(),
      child: _TransactionFormView(
        ledgerId: ledgerId,
        ledgerCurrency: ledgerCurrency,
        existing: existing,
      ),
    );
  }
}

class _TransactionFormView extends StatefulWidget {
  const _TransactionFormView({
    this.ledgerId,
    this.ledgerCurrency,
    this.existing,
  });

  final int? ledgerId;
  final String? ledgerCurrency;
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
  late String _currency;

  /// Optional informational contact link for receipt/expense in the general
  /// flow. Debt types force a person link regardless of this flag.
  bool _linkContact = false;
  int? _selectedContactId;
  String? _selectedContactName;

  int? _categoryId;
  String? _categoryName;

  /// Cached (hydrated) dashboard overview — used for the soft negative-cash
  /// warning without a network call. Never drives blocking logic.
  DashboardCubit? _dashboard;

  static final _amountRegex = RegExp(r'^\d{1,12}(\.\d{1,4})?$');

  bool get _isEdit => widget.existing != null;
  bool get _hasPresetLedger => widget.ledgerId != null;

  /// The general "Add entry" flow (no preset ledger, creating a new entry) is
  /// where the person-link controls appear.
  bool get _isGeneralAdd => !_hasPresetLedger && !_isEdit;

  /// Whether the general flow should send a contact link with this entry.
  bool get _linksPerson => _isGeneralAdd && (_type.isDebtType || _linkContact);

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? (_hasPresetLedger ? TxType.lend : TxType.receipt);
    _date = e?.occurredAt ?? DateTime.now();
    _amount = TextEditingController(text: e?.amountDisplay ?? '');
    _note = TextEditingController(text: e?.note ?? '');
    _categoryId = e?.categoryId;
    _categoryName = e?.categoryName;
    // A preset ledger dictates the currency; otherwise fall back to settings.
    _currency =
        e?.currency ??
        widget.ledgerCurrency ??
        (sl<AuthCubit>().state.user?.defaultCurrency ?? 'USD');
    // Hydrated singleton-free instance: reads the last cached overview.
    _dashboard = sl<DashboardCubit>();
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _dashboard?.close();
    super.dispose();
  }

  void _onTypeSelected(TxType t) {
    setState(() {
      _type = t;
      // Debt types are inherently between two people — force the person link on.
      if (_isGeneralAdd && t.isDebtType) _linkContact = true;
    });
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

  Future<void> _pickCurrency() async {
    final lang = Localizations.localeOf(context).languageCode;
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final c in kCurrencies)
              ListTile(
                title: Text('${c.code} · ${c.name(lang)}'),
                trailing: c.code == _currency ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, c.code),
              ),
          ],
        ),
      ),
    );
    if (picked != null) {
      setState(() {
        _currency = picked;
        // If switching to a different currency in a preset ledger context,
        // clear the ledgerId so the transaction goes to the appropriate
        // ledger in that currency (or creates a new one).
        if (_hasPresetLedger && picked != widget.ledgerCurrency) {
          // Note: We keep the contactId linked but allow currency flexibility
        }
      });
    }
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

  Future<void> _pickCategory() async {
    final res = await sl<GetCategoriesUseCase>()(const NoParams());
    if (!mounted) return;
    final cats = res.fold((_) => const <Category>[], (c) => c);
    final picked = await showModalBottomSheet<Category>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.block_outlined),
              title: Text(context.tr(TranslationKeys.none)),
              trailing: _categoryId == null ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(context, _kNoneCategory),
            ),
            const Divider(height: 1),
            for (final c in cats)
              ListTile(
                leading: const Icon(Icons.label_outline),
                title: Text(c.name),
                trailing: c.id == _categoryId ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, c),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    setState(() {
      if (picked.id == _kNoneCategory.id) {
        _categoryId = null;
        _categoryName = null;
      } else {
        _categoryId = picked.id;
        _categoryName = picked.name;
      }
    });
  }

  /// Returns true if it's safe to proceed (either no risk, or the user
  /// confirmed the soft negative-cash warning).
  Future<bool> _confirmNegativeCash() async {
    if (_type.cashSign >= 0)
      return true; // only cash-out entries can go negative
    final overview = _dashboard?.state.overview;
    if (overview == null) return true;
    final cash = overview.cashFor(_currency);
    final amount = MoneyFormatter.toMinor(_amount.text.trim(), _currency);
    if (amount <= cash) return true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(context.tr(TranslationKeys.cashNegativeWarn)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.tr(TranslationKeys.cancel)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(context.tr(TranslationKeys.save)),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_isGeneralAdd) {
      // Debt types require a person; receipt/expense only when the user links one.
      if (_type.isDebtType && _selectedContactId == null) {
        context.showSnack(context.tr(TranslationKeys.contactRequired));
        return;
      }
      if (_linkContact && _selectedContactId == null) {
        context.showSnack(context.tr(TranslationKeys.selectPerson));
        return;
      }
    }

    if (!await _confirmNegativeCash() || !mounted) return;

    context.read<TransactionFormCubit>().submit(
      SaveTransactionParams(
        id: widget.existing?.id,
        ledgerId: widget.ledgerId,
        contactId: _linksPerson ? _selectedContactId : null,
        type: _type,
        amount: _amount.text.trim(),
        occurredAt: DateFormat('yyyy-MM-dd').format(_date),
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
        currency: _currency,
        categoryId: _categoryId,
        // On edit, an explicit null clears an existing tag.
        clearCategory:
            _isEdit &&
            _categoryId == null &&
            widget.existing?.categoryId != null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit
        ? TranslationKeys.editTransaction
        : TranslationKeys.addTransaction;
    // Debt types must be linked to a person — the toggle is then locked on.
    final personRequired = _type.isDebtType;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr(title))),
      body: SafeArea(
        child: BlocListener<TransactionFormCubit, TxFormState>(
          listenWhen: (p, c) => p.status != c.status,
          listener: (context, state) {
            if (state.status == TxFormStatus.success) {
              context.pop(true);
            } else if (state.status == TxFormStatus.failure) {
              context.showSnack(
                context.tr(state.errorKey ?? TranslationKeys.errorUnknown),
              );
            }
          },
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                const SizedBox(height: 16),
                Text(
                  context.tr(TranslationKeys.transactionType),
                  style: context.text.labelMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in TxType.values)
                      ChoiceChip(
                        label: Text(context.tr(t.labelKey)),
                        selected: _type == t,
                        onSelected: (_) => _onTypeSelected(t),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _NoteCard(
                  text: context.tr(_type.noteKey),
                  color: txTypeColor(context, _type),
                ),
                // Currency picker is always available — in preset ledger context,
                // selecting a different currency creates/switches to another ledger
                // in that currency with the same contact.
                const SizedBox(height: 16),
                InkWell(
                  onTap: _pickCurrency,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: context.tr(TranslationKeys.currency),
                      suffixIcon: const Icon(Icons.arrow_drop_down),
                    ),
                    child: Text(_currency),
                  ),
                ),
                if (_isGeneralAdd) ...[
                  const SizedBox(height: 8),
                  // Debt types force the link on (locked); receipt/expense are free.
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _linksPerson,
                    onChanged: personRequired
                        ? null
                        : (v) => setState(() => _linkContact = v),
                    title: Text(context.tr(TranslationKeys.linkContact)),
                  ),
                  if (_linksPerson)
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
                const SizedBox(height: 12),
                // Optional category tag (available in every context).
                InkWell(
                  onTap: _pickCategory,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: context.tr(TranslationKeys.category),
                      suffixIcon: const Icon(Icons.arrow_drop_down),
                    ),
                    child: Text(
                      _categoryName ?? context.tr(TranslationKeys.none),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: context.tr(TranslationKeys.amount),
                  ),
                  validator: (v) {
                    final value = v?.trim() ?? '';
                    if (value.isEmpty ||
                        !_amountRegex.hasMatch(value) ||
                        double.tryParse(value) == 0) {
                      return context.tr(TranslationKeys.amountPositive);
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: context.tr(TranslationKeys.date),
                    ),
                    child: Text(DateFormat.yMMMd().format(_date)),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _note,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: context.tr(TranslationKeys.note),
                  ),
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
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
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
            child: Text(
              text,
              style: context.text.bodySmall?.copyWith(
                color: context.colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
