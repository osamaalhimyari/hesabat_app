import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/cache/offline_cache.dart';
import '/core/localization/translation_keys.dart';
import '../../../domain/entities/ledger.dart';
import '../../../domain/usecases/archive_ledger_usecase.dart';
import '../../../domain/usecases/get_archived_ledgers_usecase.dart';
import '../../../domain/usecases/get_current_ledger_usecase.dart';
import '../../../domain/usecases/start_new_ledger_usecase.dart';
import 'contact_detail_state.dart';

/// Owns the two-tab contact detail: the current (active) ledger and the list of
/// archived ledgers, plus the archive / start-new lifecycle actions.
///
/// Offline-first: the last-known ledgers for the contact are cached in
/// [OfflineCache] and shown instantly, so the account stays readable without a
/// connection while [load] refreshes it in the background.
class ContactDetailCubit extends Cubit<ContactDetailState> {
  ContactDetailCubit(
    this._getCurrent,
    this._getArchived,
    this._archive,
    this._startNew,
    this._cache,
  ) : super(const ContactDetailState());

  final GetCurrentLedgerUseCase _getCurrent;
  final GetArchivedLedgersUseCase _getArchived;
  final ArchiveLedgerUseCase _archive;
  final StartNewLedgerUseCase _startNew;
  final OfflineCache _cache;

  int? _contactId;

  Future<void> load(int contactId, {String? currency}) async {
    _contactId = contactId;
    final wantCurrency = currency ?? state.selectedCurrency;

    // Paint the cached snapshot for this currency first — on a cold, offline
    // start it is the only thing the screen will ever have.
    final cached = _readCache(contactId, wantCurrency);
    emit((cached ?? state).copyWith(
      status: ContactDetailStatus.loading,
      selectedCurrency: wantCurrency,
      clearError: true,
    ));

    final currentRes = await _getCurrent(GetCurrentLedgerParams(contactId, currency: wantCurrency));
    final archivedRes = await _getArchived(contactId);

    Ledger? current;
    var archived = const <Ledger>[];
    String? error;
    currentRes.fold((f) => error = f.message, (l) => current = l);
    archivedRes.fold((f) => error ??= f.message, (l) => archived = l);

    if (current == null) {
      // Offline / server error: keep showing what we have instead of blanking
      // the account. Only report a failure when there is nothing to show.
      final hasCached = state.currentLedger != null;
      emit(state.copyWith(
        status: hasCached ? ContactDetailStatus.ready : ContactDetailStatus.failure,
        errorKey: error ?? TranslationKeys.errorUnknown,
      ));
      return;
    }
    emit(state.copyWith(
      status: ContactDetailStatus.ready,
      currentLedger: current,
      // Track the currency actually returned (may differ when none was requested).
      selectedCurrency: current!.currency,
      archived: archived,
      clearError: true,
    ));
    await _writeCache(contactId, wantCurrency, current!, archived);
    // Also index it under the currency the server picked, so the next cold
    // start (which asks for no currency in particular) finds this snapshot.
    if (wantCurrency != current!.currency) {
      await _writeCache(contactId, current!.currency, current!, archived);
    }
  }

  ContactDetailState? _readCache(int contactId, String? currency) {
    final json = _cache.read(OfflineCacheKeys.contactDetail(contactId, currency));
    final current = json?['current'];
    if (current is! Map) return null;
    return ContactDetailState(
      status: ContactDetailStatus.ready,
      currentLedger: Ledger.fromJson(Map<String, dynamic>.from(current)),
      selectedCurrency: currency,
      archived: (json?['archived'] as List? ?? const [])
          .whereType<Map>()
          .map((m) => Ledger.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }

  Future<void> _writeCache(
    int contactId,
    String? currency,
    Ledger current,
    List<Ledger> archived,
  ) => _cache.write(OfflineCacheKeys.contactDetail(contactId, currency), {
    'current': current.toJson(),
    'archived': archived.map((l) => l.toJson()).toList(),
  });

  /// Switch the account to a different currency's active ledger (created on the
  /// backend if the contact has no entries in it yet).
  Future<void> selectCurrency(String currency) async {
    if (_contactId == null || currency == state.selectedCurrency) return;
    await load(_contactId!, currency: currency);
  }

  Future<void> refresh() async {
    if (_contactId != null) await load(_contactId!);
  }

  Future<void> archiveCurrent() async {
    final id = state.currentLedger?.id;
    final cid = _contactId;
    if (id == null || cid == null) return;
    emit(state.copyWith(actionBusy: true, clearError: true));
    final res = await _archive(id);
    await res.fold(
      (f) async => emit(state.copyWith(actionBusy: false, errorKey: f.message)),
      (_) async {
        await load(cid);
        emit(state.copyWith(actionBusy: false));
      },
    );
  }

  Future<void> startNew() async {
    final cid = _contactId;
    if (cid == null) return;
    emit(state.copyWith(actionBusy: true, clearError: true));
    final res = await _startNew(cid);
    await res.fold(
      (f) async => emit(state.copyWith(actionBusy: false, errorKey: f.message)),
      (_) async {
        await load(cid);
        emit(state.copyWith(actionBusy: false));
      },
    );
  }
}
