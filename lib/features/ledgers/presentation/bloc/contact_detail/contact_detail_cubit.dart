import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/localization/translation_keys.dart';
import '../../../domain/entities/ledger.dart';
import '../../../domain/usecases/archive_ledger_usecase.dart';
import '../../../domain/usecases/get_archived_ledgers_usecase.dart';
import '../../../domain/usecases/get_current_ledger_usecase.dart';
import '../../../domain/usecases/start_new_ledger_usecase.dart';
import 'contact_detail_state.dart';

/// Owns the two-tab contact detail: the current (active) ledger and the list of
/// archived ledgers, plus the archive / start-new lifecycle actions.
class ContactDetailCubit extends Cubit<ContactDetailState> {
  ContactDetailCubit(this._getCurrent, this._getArchived, this._archive, this._startNew)
      : super(const ContactDetailState());

  final GetCurrentLedgerUseCase _getCurrent;
  final GetArchivedLedgersUseCase _getArchived;
  final ArchiveLedgerUseCase _archive;
  final StartNewLedgerUseCase _startNew;

  int? _contactId;

  Future<void> load(int contactId, {String? currency}) async {
    _contactId = contactId;
    final wantCurrency = currency ?? state.selectedCurrency;
    emit(state.copyWith(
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
      emit(state.copyWith(
        status: ContactDetailStatus.failure,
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
  }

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
