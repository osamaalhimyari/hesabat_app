import 'package:dartz/dartz.dart';

import '/core/errors/failures.dart';
import '../entities/contact.dart';
import '../entities/device_contact.dart';
import '../entities/import_result.dart';

abstract class ContactsRepository {
  Future<Either<Failure, List<Contact>>> getContacts({bool onlyOutstanding, String? search});

  Future<Either<Failure, Contact>> createContact({required String name, String? phone});

  /// Bulk import device contacts (deduped server-side by `deviceContactId`).
  /// Chunks large selections to the backend's per-call cap.
  Future<Either<Failure, ImportResult>> importContacts(List<DeviceContact> contacts);
}
