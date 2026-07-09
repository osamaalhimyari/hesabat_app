import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/contact.dart';
import '../repositories/contacts_repository.dart';

class CreateContactParams extends Equatable {
  final String name;
  final String? phone;
  const CreateContactParams({required this.name, this.phone});
  @override
  List<Object?> get props => [name, phone];
}

class CreateContactUseCase extends UseCase<Contact, CreateContactParams> {
  CreateContactUseCase(this._repository);
  final ContactsRepository _repository;

  @override
  Future<Either<Failure, Contact>> call(CreateContactParams params) =>
      _repository.createContact(name: params.name, phone: params.phone);
}
