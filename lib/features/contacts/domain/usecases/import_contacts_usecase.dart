import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/device_contact.dart';
import '../entities/import_result.dart';
import '../repositories/contacts_repository.dart';

class ImportContactsParams extends Equatable {
  final List<DeviceContact> contacts;
  const ImportContactsParams(this.contacts);
  @override
  List<Object?> get props => [contacts];
}

/// Import the selected device contacts. The repository chunks the request to
/// the backend's 500-per-call cap and aggregates the totals.
class ImportContactsUseCase extends UseCase<ImportResult, ImportContactsParams> {
  ImportContactsUseCase(this._repository);
  final ContactsRepository _repository;

  @override
  Future<Either<Failure, ImportResult>> call(ImportContactsParams params) =>
      _repository.importContacts(params.contacts);
}
