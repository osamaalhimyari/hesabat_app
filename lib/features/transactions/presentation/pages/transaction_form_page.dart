import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '/core/constants/currencies.dart';
import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/core/statements/statement_scope.dart';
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

/// What an entry IS: a plain wallet move, a debt with a person, the user's own
/// money kept with a person (custody/أمانة), or a due — a debt for money that
/// never passed through the wallet.
enum _EntryKind { wallet, debt, held, dues }

/// The three custody actions (direction control for [_EntryKind.held]).
enum _HoldAction { keep, takeBack, paidOut }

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
  /// What this entry is: a plain wallet move, a debt with a person, or money
  /// the user keeps WITH a person (custody/أمانة). Combined with the direction
  /// controls this derives the backend [_type].
  late _EntryKind _kind;

  /// Money direction for wallet/debt kinds: true = Give (money leaves my
  /// wallet), false = Take (money comes in).
  late bool _isGive;

  /// Action for the held kind: keep with him / take back / he paid out for me.
  late _HoldAction _holdAction;
  late DateTime _date;
  late String _currency;

  int? _selectedContactId;
  String? _selectedContactName;

  int? _categoryId;
  String? _categoryName;

  /// Whether the "More options" block is open. It starts open only when it
  /// holds something the user would otherwise not see (see [initState]).
  bool _moreOpen = false;

  /// Cached (hydrated) dashboard overview — used for the soft negative-cash
  /// warning without a network call. Never drives blocking logic.
  DashboardCubit? _dashboard;

  static final _amountRegex = RegExp(r'^\d{1,12}(\.\d{1,4})?$');

  bool get _isEdit => widget.existing != null;
  bool get _hasPresetLedger => widget.ledgerId != null;

  /// The general "Add entry" flow (no preset ledger, creating a new entry) is
  /// where the person-link controls appear.
  bool get _isGeneralAdd => !_hasPresetLedger && !_isEdit;

  /// The backend type derived from the kind + direction controls:
  ///   wallet: Give → expense · Take → receipt
  ///   debt:   Give → lend    · Take → borrow
  ///   held:   keep → hold_deposit · take back → hold_withdraw ·
  ///           he paid out → hold_spend
  ///   dues:   owed to me → due_to_me · owed by me → due_from_me
  ///
  /// The first direction slot (`_isGive`) always means "the balance ends up in
  /// my favour" — lend and due_to_me sit in the same slot.
  TxType get _type => switch (_kind) {
        _EntryKind.wallet => _isGive ? TxType.expense : TxType.receipt,
        _EntryKind.debt => _isGive ? TxType.lend : TxType.borrow,
        _EntryKind.dues => _isGive ? TxType.dueToMe : TxType.dueFromMe,
        _EntryKind.held => switch (_holdAction) {
            _HoldAction.keep => TxType.holdDeposit,
            _HoldAction.takeBack => TxType.holdWithdraw,
            _HoldAction.paidOut => TxType.holdSpend,
          },
      };

  /// Whether the general flow should send a contact link with this entry —
  /// debts and held money are always with a person.
  bool get _linksPerson => _isGeneralAdd && _kind != _EntryKind.wallet;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    // Seed kind + direction from the existing entry (or a sensible default:
    // an account starts as a loan, a general entry as a receipt).
    final base = e?.type ?? (_hasPresetLedger ? TxType.lend : TxType.receipt);
    // Dues are checked before debts: they carry a debt sign too, so the plain
    // `isDebtType` branch would swallow them.
    _kind = base.isHoldType
        ? _EntryKind.held
        : base.isDueType
            ? _EntryKind.dues
            : base.isDebtType
                ? _EntryKind.debt
                : _EntryKind.wallet;
    // First slot = the balance ends up in my favour. For money-moving types
    // that is cash leaving my wallet (Give); a due moves no cash, so it goes by
    // the debt direction instead.
    _isGive = base.isDueType ? base.debtSign > 0 : base.cashSign < 0;
    _holdAction = switch (base) {
      TxType.holdWithdraw => _HoldAction.takeBack,
      TxType.holdSpend => _HoldAction.paidOut,
      _ => _HoldAction.keep,
    };
    _date = e?.occurredAt ?? DateTime.now();
    // A year closed "as of today" locks today too: a new entry then starts on
    // the first open day instead of being refused on save.
    final open = StatementScope.I.currentStart;
    if (e == null && open != null && _date.isBefore(open)) _date = open;
    _amount = TextEditingController(text: e?.amountDisplay ?? '');
    _note = TextEditingController(text: e?.note ?? '');
    _categoryId = e?.categoryId;
    _categoryName = e?.categoryName;
    // A preset ledger dictates the currency; otherwise fall back to settings.
    _currency =
        e?.currency ??
        widget.ledgerCurrency ??
        (sl<AuthCubit>().state.user?.defaultCurrency ?? 'USD');
    // Open "More options" up front when the entry uses something inside it.
    _moreOpen = _kind == _EntryKind.held ||
        _kind == _EntryKind.dues ||
        (_hasPresetLedger && _kind == _EntryKind.wallet) ||
        _categoryId != null;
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

  /// Label of a direction button. `inMyFavour` is the first slot (lend / owed
  /// to me / money leaving my wallet).
  String _directionLabel(bool inMyFavour) => switch (_kind) {
        _EntryKind.dues => inMyFavour ? TranslationKeys.dueToMe : TranslationKeys.dueFromMe,
        _EntryKind.debt => inMyFavour ? TranslationKeys.iGaveHim : TranslationKeys.iTookFromHim,
        _ => inMyFavour ? TranslationKeys.moneyOut : TranslationKeys.moneyIn,
      };

  Widget _kindChip(_EntryKind kind, String labelKey) {
    // A personal entry being edited has no person, so it can only stay a
    // wallet entry (same rule as before).
    final allowed = kind == _EntryKind.wallet || _hasPresetLedger || _isGeneralAdd;
    return ChoiceChip(
      label: Text(context.tr(labelKey)),
      selected: _kind == kind,
      onSelected: allowed
          ? (_) => setState(() {
                _kind = kind;
                // "Only my wallet" has no person attached.
                if (kind == _EntryKind.wallet && _isGeneralAdd) {
                  _selectedContactId = null;
                  _selectedContactName = null;
                }
              })
          : null,
    );
  }

  DateTime _earliestDate() {
    final open = StatementScope.I.currentStart ?? DateTime(2000);
    return _date.isBefore(open) ? _date : open;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      // Dates inside an archived year are locked, so do not offer them (an
      // entry already dated there keeps its own date selectable).
      firstDate: _earliestDate(),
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
    if (picked != null) setState(() => _currency = picked);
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
        // Naming a person makes this an entry WITH them — a debt by default
        // (kept / dues can still be chosen under "More options").
        if (_kind == _EntryKind.wallet) _kind = _EntryKind.debt;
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
    if (_type.cashSign >= 0) {
      return true; // only cash-out entries can go negative
    }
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

    // A general debt or held entry must name a person.
    if (_linksPerson && _selectedContactId == null) {
      context.showSnack(context.tr(TranslationKeys.contactRequired));
      return;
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
                // 1) How much — the one thing every entry needs. The currency
                //    sits inside the field instead of taking its own row.
                TextFormField(
                  controller: _amount,
                  autofocus: !_isEdit,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: context.text.headlineSmall,
                  decoration: InputDecoration(
                    labelText: context.tr(TranslationKeys.amount),
                    // In an account the currency is fixed to that ledger.
                    suffixIcon: TextButton.icon(
                      onPressed: _hasPresetLedger ? null : _pickCurrency,
                      iconAlignment: IconAlignment.end,
                      icon: Icon(
                        _hasPresetLedger ? Icons.lock_outline : Icons.arrow_drop_down,
                        size: 18,
                      ),
                      label: Text(_currency),
                    ),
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
                // 2) Which way — two plain choices (three for money kept with
                //    him). The wording follows the kind of entry.
                if (_kind == _EntryKind.held)
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<_HoldAction>(
                      segments: [
                        ButtonSegment(
                          value: _HoldAction.keep,
                          label: Text(context.tr(TranslationKeys.keepWithHim)),
                        ),
                        ButtonSegment(
                          value: _HoldAction.takeBack,
                          label: Text(context.tr(TranslationKeys.takeBack)),
                        ),
                        ButtonSegment(
                          value: _HoldAction.paidOut,
                          label: Text(context.tr(TranslationKeys.paidOutForMe)),
                        ),
                      ],
                      selected: {_holdAction},
                      onSelectionChanged: (s) => setState(() => _holdAction = s.first),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<bool>(
                      // Same two slots throughout: the first is always the one
                      // that puts the balance in my favour (lend / owed to me).
                      segments: [
                        ButtonSegment(
                          value: true,
                          icon: const Icon(Icons.north_east),
                          label: Text(context.tr(_directionLabel(true))),
                        ),
                        ButtonSegment(
                          value: false,
                          icon: const Icon(Icons.south_west),
                          label: Text(context.tr(_directionLabel(false))),
                        ),
                      ],
                      selected: {_isGive},
                      onSelectionChanged: (s) => setState(() => _isGive = s.first),
                    ),
                  ),
                const SizedBox(height: 12),
                // Plain-language line saying exactly what this entry does.
                _NoteCard(
                  text: context.tr(_type.noteKey),
                  color: txTypeColor(context, _type),
                ),
                // 3) With whom — only in the general form (an account already
                //    knows its person). Picking someone makes it a debt with
                //    them; clearing it goes back to "only my wallet".
                if (_isGeneralAdd) ...[
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: _pickPerson,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: context.tr(TranslationKeys.personOptional),
                        suffixIcon: _selectedContactId == null
                            ? const Icon(Icons.person_outline)
                            : IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () => setState(() {
                                  _selectedContactId = null;
                                  _selectedContactName = null;
                                  _kind = _EntryKind.wallet;
                                }),
                              ),
                      ),
                      child: Text(
                        _selectedContactName ?? context.tr(TranslationKeys.onlyMe),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _note,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: context.tr(TranslationKeys.note),
                  ),
                ),
                const SizedBox(height: 4),
                // 4) Everything else. Closed by default; its subtitle still
                //    shows the date and category so nothing is hidden blindly.
                Theme(
                  data: context.theme.copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 8),
                    initiallyExpanded: _moreOpen,
                    onExpansionChanged: (v) => _moreOpen = v,
                    title: Text(context.tr(TranslationKeys.moreOptions)),
                    subtitle: Text(
                      [
                        DateFormat.yMMMd().format(_date),
                        ?_categoryName,
                      ].join(' · '),
                      style: context.text.bodySmall,
                    ),
                    children: [
                      // Kind of entry. Debt/Kept/Dues need a person, so they
                      // are disabled when editing a personal entry.
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Wrap(
                          spacing: 8,
                          children: [
                            _kindChip(_EntryKind.wallet, TranslationKeys.kindWallet),
                            _kindChip(_EntryKind.debt, TranslationKeys.kindDebt),
                            _kindChip(_EntryKind.held, TranslationKeys.kindHeld),
                            _kindChip(_EntryKind.dues, TranslationKeys.kindDues),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: context.tr(TranslationKeys.date),
                            suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                          ),
                          child: Text(DateFormat.yMMMd().format(_date)),
                        ),
                      ),
                      const SizedBox(height: 12),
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
                    ],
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
