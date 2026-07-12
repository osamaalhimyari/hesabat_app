import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/entities/device_contact.dart';

/// The three permission outcomes the import UI branches on. Keeps the plugin's
/// richer `PermissionStatus` out of the cubit/UI so they stay testable.
enum DeviceContactsPermission { granted, denied, permanentlyDenied }

/// Reads the device address book behind an interface so [ImportContactsCubit]
/// can be tested without the platform plugins.
abstract class DeviceContactsDataSource {
  /// Request (or re-check) the contacts permission.
  Future<DeviceContactsPermission> ensurePermission();

  /// Load device contacts (name + first phone). Skips nameless entries.
  Future<List<DeviceContact>> load();

  /// Open the OS app-settings page (for a permanently-denied permission).
  Future<void> openSettings();
}

class DeviceContactsDataSourceImpl implements DeviceContactsDataSource {
  @override
  Future<DeviceContactsPermission> ensurePermission() async {
    final status = await Permission.contacts.request();
    if (status.isGranted || status.isLimited) return DeviceContactsPermission.granted;
    if (status.isPermanentlyDenied || status.isRestricted) {
      return DeviceContactsPermission.permanentlyDenied;
    }
    return DeviceContactsPermission.denied;
  }

  @override
  Future<List<DeviceContact>> load() async {
    final contacts = await FlutterContacts.getContacts(withProperties: true);
    return contacts
        .where((c) => c.displayName.trim().isNotEmpty)
        .map((c) => DeviceContact(
              id: c.id,
              name: c.displayName.trim(),
              phone: c.phones.isNotEmpty ? c.phones.first.number.trim() : null,
            ))
        .toList(growable: false);
  }

  @override
  Future<void> openSettings() => openAppSettings();
}
