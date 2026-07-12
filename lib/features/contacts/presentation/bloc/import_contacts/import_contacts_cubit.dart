import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/localization/translation_keys.dart';
import '../../../data/datasources/device_contacts_datasource.dart';
import '../../../domain/usecases/import_contacts_usecase.dart';
import 'import_contacts_state.dart';

/// Drives the phone-contacts import flow: permission → load → multi-select →
/// import. Depends on the [DeviceContactsDataSource] interface (platform) and
/// [ImportContactsUseCase] (network) so it stays unit-testable.
class ImportContactsCubit extends Cubit<ImportContactsState> {
  ImportContactsCubit(this._device, this._import) : super(const ImportContactsState());

  final DeviceContactsDataSource _device;
  final ImportContactsUseCase _import;

  /// Ask for permission (re-checked every entry) and, if granted, load contacts.
  Future<void> start() async {
    emit(state.copyWith(status: ImportStatus.requestingPermission, clearError: true));
    final permission = await _device.ensurePermission();
    switch (permission) {
      case DeviceContactsPermission.granted:
        await _load();
      case DeviceContactsPermission.denied:
        emit(state.copyWith(status: ImportStatus.permissionDenied));
      case DeviceContactsPermission.permanentlyDenied:
        emit(state.copyWith(status: ImportStatus.permissionPermanentlyDenied));
    }
  }

  Future<void> _load() async {
    emit(state.copyWith(status: ImportStatus.loading, clearError: true));
    try {
      final devices = await _device.load();
      emit(state.copyWith(status: ImportStatus.ready, devices: devices));
    } catch (_) {
      emit(state.copyWith(status: ImportStatus.failure, errorKey: TranslationKeys.errorUnknown));
    }
  }

  Future<void> openSettings() => _device.openSettings();

  void setQuery(String query) => emit(state.copyWith(query: query));

  void toggle(String id) {
    final next = Set<String>.from(state.selectedIds);
    if (!next.add(id)) next.remove(id);
    emit(state.copyWith(selectedIds: next));
  }

  /// Select every currently-visible contact (respects the search filter).
  void selectAllVisible() {
    final next = Set<String>.from(state.selectedIds)..addAll(state.visible.map((c) => c.id));
    emit(state.copyWith(selectedIds: next));
  }

  void clearAll() => emit(state.copyWith(selectedIds: const {}));

  Future<void> importSelected() async {
    if (state.selectedIds.isEmpty || state.status == ImportStatus.importing) return;
    final chosen = state.devices.where((c) => state.selectedIds.contains(c.id)).toList(growable: false);

    emit(state.copyWith(status: ImportStatus.importing, clearError: true));
    final res = await _import(ImportContactsParams(chosen));
    res.fold(
      (f) => emit(state.copyWith(status: ImportStatus.failure, errorKey: f.message)),
      (result) => emit(state.copyWith(
        status: ImportStatus.success,
        imported: result.imported,
        skipped: result.skipped,
        clearError: true,
      )),
    );
  }
}
