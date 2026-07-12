import 'package:equatable/equatable.dart';

import '../../../domain/entities/device_contact.dart';

enum ImportStatus {
  initial,
  requestingPermission,
  permissionDenied,
  permissionPermanentlyDenied,
  loading,
  ready,
  importing,
  success,
  failure,
}

class ImportContactsState extends Equatable {
  const ImportContactsState({
    this.status = ImportStatus.initial,
    this.devices = const [],
    this.selectedIds = const {},
    this.query = '',
    this.imported = 0,
    this.skipped = 0,
    this.errorKey,
  });

  final ImportStatus status;
  final List<DeviceContact> devices; // full loaded list
  final Set<String> selectedIds; // chosen deviceContactIds
  final String query; // search filter
  final int imported;
  final int skipped;
  final String? errorKey;

  /// The device contacts matching the current [query] (derived).
  List<DeviceContact> get visible {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return devices;
    return devices
        .where((c) => c.name.toLowerCase().contains(q) || (c.phone?.contains(query.trim()) ?? false))
        .toList(growable: false);
  }

  int get selectedCount => selectedIds.length;
  bool get isBusy => status == ImportStatus.importing || status == ImportStatus.loading;

  /// True when every currently-visible contact is selected.
  bool get allVisibleSelected {
    final vis = visible;
    return vis.isNotEmpty && vis.every((c) => selectedIds.contains(c.id));
  }

  ImportContactsState copyWith({
    ImportStatus? status,
    List<DeviceContact>? devices,
    Set<String>? selectedIds,
    String? query,
    int? imported,
    int? skipped,
    String? errorKey,
    bool clearError = false,
  }) {
    return ImportContactsState(
      status: status ?? this.status,
      devices: devices ?? this.devices,
      selectedIds: selectedIds ?? this.selectedIds,
      query: query ?? this.query,
      imported: imported ?? this.imported,
      skipped: skipped ?? this.skipped,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
    );
  }

  @override
  List<Object?> get props => [status, devices, selectedIds, query, imported, skipped, errorKey];
}
