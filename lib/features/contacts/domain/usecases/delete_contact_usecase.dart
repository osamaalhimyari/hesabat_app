import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../repositories/contacts_repository.dart';

class DeleteContactParams extends Equatable {
  final int id;

  /// Also delete the contact's entries. Without it the server refuses a
  /// contact that has any (failure key `contact_has_entries`).
  final bool force;
  const DeleteContactParams(this.id, {this.force = false});
  @override
  List<Object?> get props => [id, force];
}

class DeleteContactUseCase extends UseCase<Unit, DeleteContactParams> {
  DeleteContactUseCase(this._repository);
  final ContactsRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(DeleteContactParams params) =>
      _repository.deleteContact(params.id, force: params.force);
}
