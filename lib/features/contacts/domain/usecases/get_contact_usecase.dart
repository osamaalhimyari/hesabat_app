import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/contact.dart';
import '../repositories/contacts_repository.dart';

/// A single contact by id (used when a page was opened without the object).
class GetContactUseCase extends UseCase<Contact, int> {
  GetContactUseCase(this._repository);
  final ContactsRepository _repository;

  @override
  Future<Either<Failure, Contact>> call(int id) => _repository.getContact(id);
}
