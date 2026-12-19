import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/contact.dart';
import '../repositories/contacts_repository.dart';

class UpdateContactParams extends Equatable {
  final int id;
  final String name;

  /// Null clears the stored phone number.
  final String? phone;
  const UpdateContactParams({required this.id, required this.name, this.phone});
  @override
  List<Object?> get props => [id, name, phone];
}

class UpdateContactUseCase extends UseCase<Contact, UpdateContactParams> {
  UpdateContactUseCase(this._repository);
  final ContactsRepository _repository;

  @override
  Future<Either<Failure, Contact>> call(UpdateContactParams params) =>
      _repository.updateContact(id: params.id, name: params.name, phone: params.phone);
}
