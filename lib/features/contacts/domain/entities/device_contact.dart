import 'package:equatable/equatable.dart';

/// A contact read from the device address book (OS-owned). [id] is the stable
/// OS contact id, sent to the backend as `deviceContactId` for idempotent
/// dedupe on re-import.
class DeviceContact extends Equatable {
  final String id;
  final String name;
  final String? phone;

  const DeviceContact({required this.id, required this.name, this.phone});

  @override
  List<Object?> get props => [id, name, phone];
}
