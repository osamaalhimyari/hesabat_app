import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '/core/constants/currencies.dart';
import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/core/utils/money_formatter.dart';
import '/features/contacts/domain/entities/contact.dart';
import '/features/contacts/domain/usecases/delete_contact_usecase.dart';
import '/features/contacts/domain/usecases/get_contact_usecase.dart';
import '/features/dashboard/presentation/widgets/segment_donut.dart';
import '/features/summary/presentation/bloc/summary_cubit.dart';
import '/features/statements/presentation/bloc/statements_cubit.dart';
import '/features/statements/presentation/widgets/year_switcher.dart';
import '/features/summary/presentation/bloc/summary_state.dart';
import '/features/transactions/domain/entities/transaction.dart';
import '/features/transactions/presentation/bloc/transactions/transactions_cubit.dart';
import '/features/transactions/presentation/bloc/transactions/transactions_state.dart';
import '/features/transactions/presentation/widgets/ledger_table.dart';
import '/injections/injection.dart';
import '/routes/routes_names.dart';
import '../../domain/entities/ledger.dart';
import '../bloc/contact_detail/contact_detail_cubit.dart';
import '../bloc/contact_detail/contact_detail_state.dart';

/// Contact detail: header (net + lend-vs-borrow chart) and two tabs —
/// Current ledger (a transaction table) and Archived ledgers.
class ContactDetailPage extends StatelessWidget {
  const ContactDetailPage({
    super.key,
    required this.contactId,
    this.contact,
  });

  final int contactId;

  /// The contact when the caller already has it (the Home list); otherwise it
  /// is fetched by id (e.g. when opened from the transactions feed).
  final Contact? contact;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ContactDetailCubit>(
          create: (_) => sl<ContactDetailCubit>()..load(contactId),
        ),
        BlocProvider<SummaryCubit>(
          create: (_) => sl<SummaryCubit>()..load(contactId),
        ),
        BlocProvider<TransactionsCubit>(create: (_) => sl<TransactionsCubit>()),
      ],
      child: _ContactDetailView(contactId: contactId, contact: contact),
    );
  }
}

class _ContactDetailView extends StatefulWidget {
  const _ContactDetailView({required this.contactId, this.contact});

  final int contactId;
  final Contact? contact;

  @override
  State<_ContactDetailView> createState() => _ContactDetailViewState();
}

class _ContactDetailViewState extends State<_ContactDetailView>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  Contact? _contact;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this)
      ..addListener(() => setState(() {}));
    _contact = widget.contact;
    if (_contact == null) _loadContact();
    // On a repeat visit the ledger comes from the offline cache before the
    // listener below is attached, so it never sees a "ledger changed" event
    // and the table stayed empty. Load its entries here in that case.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = context.read<ContactDetailCubit>().state.currentLedger?.id;
      if (id != null) context.read<TransactionsCubit>().load(id);
    });
  }

  Future<void> _loadContact() async {
    final res = await sl<GetContactUseCase>()(widget.contactId);
    if (!mounted) return;
    res.fold((_) {}, (c) => setState(() => _contact = c));
  }

  Future<void> _editContact() async {
    final contact = _contact;
    if (contact == null) return;
    final saved = await context.pushNamed(
      RoutesNames.editContact,
      pathParameters: {'contactId': '${widget.contactId}'},
      extra: contact,
    );
    if (saved is Contact && mounted) setState(() => _contact = saved);
  }

  /// Delete the contact. A contact with entries is refused by the server the
  /// first time; the user then gets a second, explicit warning before the
  /// entries are deleted along with it.
  Future<void> _deleteContact() async {
    final first = await _confirm(
      message: TranslationKeys.deleteContactConfirm,
      action: TranslationKeys.delete,
    );
    if (!first || !mounted) return;

    final delete = sl<DeleteContactUseCase>();
    var res = await delete(DeleteContactParams(widget.contactId));
    if (!mounted) return;
    var error = res.fold((f) => f.message, (_) => null);

    if (error == TranslationKeys.contactHasEntries) {
      final second = await _confirm(
        message: TranslationKeys.contactHasEntries,
        action: TranslationKeys.deleteEverything,
      );
      if (!second || !mounted) return;
      res = await delete(DeleteContactParams(widget.contactId, force: true));
      if (!mounted) return;
      error = res.fold((f) => f.message, (_) => null);
    }

    if (error != null) {
      context.showSnack(context.tr(error));
    } else {
      context.pop();
    }
  }

  Future<bool> _confirm({required String message, required String action}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Text(_contact?.name ?? dctx.tr(TranslationKeys.deleteContact)),
        content: Text(dctx.tr(message)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dctx, false),
            child: Text(dctx.tr(TranslationKeys.cancel)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dctx, true),
            style: TextButton.styleFrom(foregroundColor: dctx.colors.error),
            child: Text(dctx.tr(action)),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    await context.read<TransactionsCubit>().refresh();
    if (!mounted) return;
    await context.read<SummaryCubit>().refresh();
    if (!mounted) return;
    await context.read<ContactDetailCubit>().refresh();
  }

  /// Switch the account to another currency's ledger — an existing one, or a
  /// new one picked from the full list (the backend creates it on demand).
  Future<void> _pickAndAddCurrency() async {
    final lang = Localizations.localeOf(context).languageCode;
    final selected = context.read<ContactDetailCubit>().state.selectedCurrency;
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
                trailing: c.code == selected ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, c.code),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) {
      await context.read<ContactDetailCubit>().selectCurrency(picked);
    }
  }

  Future<void> _openAddTransaction(int ledgerId, String currency) async {
    final ok = await context.pushNamed(
      RoutesNames.transactionForm,
      pathParameters: {'contactId': '${widget.contactId}'},
      extra: {'ledgerId': ledgerId, 'currency': currency},
    );
    if (ok == true && mounted) await _refreshAll();
  }

  Future<void> _openEditTransaction(Transaction tx) async {
    final ok = await context.pushNamed(
      RoutesNames.transactionForm,
      pathParameters: {'contactId': '${widget.contactId}'},
      extra: {'ledgerId': tx.ledgerId, 'existing': tx},
    );
    if (ok == true && mounted) await _refreshAll();
  }

  void _openArchivedLedger(Ledger l) {
    context.pushNamed(
      RoutesNames.ledgerView,
      pathParameters: {
        'contactId': '${widget.contactId}',
        'ledgerId': '${l.id}',
      },
      extra: {'currency': l.currency, 'title': l.title},
    );
  }

  void _onRowTap(Transaction tx) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(sheetCtx.tr(TranslationKeys.editTransaction)),
              onTap: () {
                Navigator.pop(sheetCtx);
                _openEditTransaction(tx);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: sheetCtx.colors.error),
              title: Text(sheetCtx.tr(TranslationKeys.delete)),
              onTap: () {
                Navigator.pop(sheetCtx);
                _confirmDelete(tx);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Transaction tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        content: Text(dctx.tr(TranslationKeys.deleteTransactionConfirm)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dctx, false),
            child: Text(dctx.tr(TranslationKeys.cancel)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dctx, true),
            child: Text(dctx.tr(TranslationKeys.delete)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<TransactionsCubit>().deleteTransaction(tx.id);
      if (!mounted) return;
      await context.read<SummaryCubit>().refresh();
      if (!mounted) return;
      await context.read<ContactDetailCubit>().refresh();
    }
  }

  Future<void> _archiveCurrent() async {
    await context.read<ContactDetailCubit>().archiveCurrent();
    if (!mounted) return;
    await context.read<SummaryCubit>().refresh();
  }

  Future<void> _startNew() async {
    await context.read<ContactDetailCubit>().startNew();
    if (!mounted) return;
    await context.read<SummaryCubit>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<ContactDetailCubit>().state;
    final currentLedger = detail.currentLedger;
    // An archived year is view-only: no adding, editing or deleting entries.
    final readOnly = context.watch<StatementsCubit>().state.isArchived;
    final name = _contact?.name ?? '';

    return MultiBlocListener(
      listeners: [
        BlocListener<ContactDetailCubit, ContactDetailState>(
          // Load the current ledger's transactions whenever the active ledger changes.
          listenWhen: (p, c) => p.currentLedger?.id != c.currentLedger?.id,
          listener: (context, state) {
            final id = state.currentLedger?.id;
            if (id != null) context.read<TransactionsCubit>().load(id);
          },
        ),
        BlocListener<ContactDetailCubit, ContactDetailState>(
          // Surface a refused archive / start-new (e.g. money still held).
          listenWhen: (p, c) => c.errorKey != null && p.errorKey != c.errorKey && !c.actionBusy,
          listener: (context, state) => context.showSnack(context.tr(state.errorKey!)),
        ),
        BlocListener<StatementsCubit, StatementsState>(
          // The year on screen changed (the banner's "Current year") → reload.
          listenWhen: (p, c) => p.selection != c.selection || p.currentStart != c.currentStart,
          listener: (context, _) => _refreshAll(),
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: Text(name.isEmpty ? context.tr(TranslationKeys.contactsTitle) : name),
          actions: [
            if (detail.actionBusy)
              const Padding(
                padding: EdgeInsets.all(16),
                child: SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              PopupMenuButton<String>(
                tooltip: context.tr(TranslationKeys.ledgerActions),
                onSelected: (v) {
                  if (v == 'edit') _editContact();
                  if (v == 'delete') _deleteContact();
                  if (v == 'currency') _pickAndAddCurrency();
                  if (v == 'archive') _archiveCurrent();
                  if (v == 'new') _startNew();
                },
                itemBuilder: (menuCtx) => [
                  PopupMenuItem(
                    value: 'edit',
                    enabled: _contact != null,
                    child: Text(menuCtx.tr(TranslationKeys.editContact)),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      menuCtx.tr(TranslationKeys.deleteContact),
                      style: TextStyle(color: menuCtx.colors.error),
                    ),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'currency',
                    child: Text(menuCtx.tr(TranslationKeys.addCurrency)),
                  ),
                  PopupMenuItem(
                    value: 'archive',
                    child: Text(menuCtx.tr(TranslationKeys.archiveLedger)),
                  ),
                  PopupMenuItem(
                    value: 'new',
                    child: Text(menuCtx.tr(TranslationKeys.startNewLedger)),
                  ),
                ],
              ),
          ],
        ),
        // Without archived ledgers there are no tabs, so the table is showing.
        floatingActionButton: ((detail.archived.isEmpty || _tab.index == 0) &&
                currentLedger != null &&
                !readOnly)
            ? FloatingActionButton(
                onPressed: () => _openAddTransaction(
                  currentLedger.id,
                  currentLedger.currency,
                ),
                child: const Icon(Icons.add),
              )
            : null,
        body: _body(detail, readOnly),
      ),
    );
  }

  Widget _body(ContactDetailState detail, bool readOnly) {
    if (detail.status == ContactDetailStatus.loading &&
        detail.currentLedger == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (detail.status == ContactDetailStatus.failure &&
        detail.currentLedger == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.tr(detail.errorKey ?? TranslationKeys.errorUnknown)),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.read<ContactDetailCubit>().refresh(),
              child: Text(context.tr(TranslationKeys.retry)),
            ),
          ],
        ),
      );
    }

    final currency = detail.selectedCurrency ?? detail.currentLedger?.currency ?? 'USD';
    return Column(
      children: [
        const ArchivedYearBanner(),
        _currencyBar(currency),
        _Header(currency: currency),
        // The Current/Archived tabs only appear once something was archived;
        // until then the screen is just the statement.
        if (detail.archived.isEmpty)
          Expanded(
            child: _CurrentTab(currency: currency, onRowTap: readOnly ? null : _onRowTap),
          )
        else ...[
          TabBar(
            controller: _tab,
            tabs: [
              Tab(text: context.tr(TranslationKeys.currentLedger)),
              Tab(text: context.tr(TranslationKeys.archivedLedgers)),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _CurrentTab(currency: currency, onRowTap: readOnly ? null : _onRowTap),
                _ArchivedTab(
                  ledgers: detail.archived,
                  onOpen: _openArchivedLedger,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Horizontal chips to switch the account between its currencies — shown
  /// only when there is more than one. Currencies come from the contact's
  /// summaries (those with entries) unioned with the currently selected one.
  Widget _currencyBar(String selected) {
    final summaries = context.watch<SummaryCubit>().state.summaries;
    final currencies = <String>{...summaries.map((s) => s.currency), selected}.toList()..sort();
    final busy = context.watch<ContactDetailCubit>().state.status == ContactDetailStatus.loading;

    // One currency → nothing to switch between. Opening another currency
    // lives in the ⋮ menu ("Another currency").
    if (currencies.length < 2) return const SizedBox.shrink();

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          for (final c in currencies)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                label: Text(c),
                selected: c == selected,
                onSelected: busy
                    ? null
                    : (_) => context.read<ContactDetailCubit>().selectCurrency(c),
              ),
            ),
        ],
      ),
    );
  }
}

/// Compact rings row at the very top of the account: Received · Gave · Balance
/// for the primary currency (from the summary endpoint).
class _Header extends StatelessWidget {
  const _Header({required this.currency});

  final String currency;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SummaryCubit, SummaryState>(
      builder: (context, state) {
        // Show the selected currency's summary (empty state for a currency with
        // no entries yet, e.g. one the user just opened via the "+" chip).
        final matches = state.summaries.where((e) => e.currency == currency);
        final s = matches.isNotEmpty ? matches.first : null;
        if (s == null || s.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Row(
              children: [
                Icon(Icons.check_circle_outline, color: context.colors.outline),
                const SizedBox(width: 12),
                Text(
                  context.tr(TranslationKeys.settled),
                  style: context.text.bodyMedium,
                ),
              ],
            ),
          );
        }

        final received = s.receivedMinor;
        final gave = s.gaveMinor;
        final lent = s.lendMinor;
        final borrowed = s.borrowMinor;
        final net = s.netMinor;
        final owesYou = net > 0;
        final balanceColor = net > 0
            ? context.semantic.success
            : net < 0
            ? context.colors.error
            : context.colors.onSurface;

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          child: SegmentDonut(
            currency: s.currency,
            rows: [
              // The headline: how much they owe you, or how much you owe them.
              DonutRow(
                label: context.tr(
                  owesYou ? TranslationKeys.owesYou : TranslationKeys.youOwe,
                ),
                minor: net.abs(),
                color: balanceColor,
                inRing: false,
                emphasize: true,
              ),
              // What was carried in from earlier years (only when a year was closed).
              if (s.openingMinor != 0)
                DonutRow(
                  label: context.tr(TranslationKeys.previousBalance),
                  minor: s.openingMinor,
                  color: context.colors.onSurfaceVariant,
                  inRing: false,
                ),
              // My own money kept with him (custody/أمانة) — a second headline.
              if (s.heldMinor != 0)
                DonutRow(
                  label: context.tr(TranslationKeys.heldWithHim),
                  minor: s.heldMinor,
                  color: context.colors.tertiary,
                  inRing: false,
                  emphasize: true,
                ),
              if (lent > 0)
                DonutRow(
                  label: context.tr(TranslationKeys.lend),
                  minor: lent,
                  color: context.colors.error,
                ),
              if (borrowed > 0)
                DonutRow(
                  label: context.tr(TranslationKeys.borrow),
                  minor: borrowed,
                  color: context.semantic.success,
                ),
              // Dues sit next to their debt counterparts: same effect on the
              // balance, only without any money having changed hands.
              if (s.dueToMeMinor > 0)
                DonutRow(
                  label: context.tr(TranslationKeys.dueToMe),
                  minor: s.dueToMeMinor,
                  color: context.semantic.success,
                ),
              if (s.dueFromMeMinor > 0)
                DonutRow(
                  label: context.tr(TranslationKeys.dueFromMe),
                  minor: s.dueFromMeMinor,
                  color: context.colors.error,
                ),
              if (gave > 0)
                DonutRow(
                  label: context.tr(TranslationKeys.expense),
                  minor: gave,
                  color: context.colors.tertiaryContainer,
                ),
              if (received > 0)
                DonutRow(
                  label: context.tr(TranslationKeys.receipt),
                  minor: received,
                  color: context.colors.surfaceTint,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CurrentTab extends StatelessWidget {
  const _CurrentTab({required this.currency, this.onRowTap});

  final String currency;

  /// Null while an archived year is on screen (rows are view-only).
  final void Function(Transaction tx)? onRowTap;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TransactionsCubit, TransactionsState>(
      builder: (context, state) {
        if (state.isLoading && state.transactions.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.status == TransactionsStatus.failure &&
            state.transactions.isEmpty) {
          return Center(
            child: Text(
              context.tr(state.errorKey ?? TranslationKeys.errorUnknown),
            ),
          );
        }
        return LedgerTable(
          transactions: state.transactions,
          currency: currency,
          openingMinor: state.openingMinor,
          onRowTap: onRowTap,
        );
      },
    );
  }
}

class _ArchivedTab extends StatelessWidget {
  const _ArchivedTab({required this.ledgers, required this.onOpen});

  final List<Ledger> ledgers;
  final void Function(Ledger ledger) onOpen;

  @override
  Widget build(BuildContext context) {
    if (ledgers.isEmpty) {
      return Center(
        child: Text(
          context.tr(TranslationKeys.noArchivedLedgers),
          textAlign: TextAlign.center,
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: ledgers.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final l = ledgers[i];
        final net = l.primaryBalance;
        final subtitle =
            '${context.tr(TranslationKeys.closedOn)} ${l.closedAt != null ? DateFormat.yMMMd().format(l.closedAt!) : '-'}';
        return ListTile(
          leading: const Icon(Icons.folder_outlined),
          title: Text(
            l.title ??
                '${context.tr(TranslationKeys.openedOn)} ${DateFormat.yMMMd().format(l.openedAt)}',
          ),
          subtitle: Text(subtitle),
          trailing: net == null
              ? null
              : Text(
                  MoneyFormatter.formatWithCurrency(
                    net.balanceMinor,
                    net.currency,
                  ),
                  style: context.text.titleSmall?.copyWith(
                    color: net.balanceMinor > 0
                        ? context.semantic.success
                        : net.balanceMinor < 0
                        ? context.colors.error
                        : context.colors.onSurface,
                  ),
                ),
          onTap: () => onOpen(l),
        );
      },
    );
  }
}
