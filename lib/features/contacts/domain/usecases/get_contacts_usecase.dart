import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/contact.dart';
import '../repositories/contacts_repository.dart';

class GetContactsParams extends Equatable {
  final bool onlyOutstanding;
  final String? search;
  const GetContactsParams({this.onlyOutstanding = false, this.search});
  @override
  List<Object?> get props => [onlyOutstanding, search];
}

class GetContactsUseCase extends UseCase<List<Contact>, GetContactsParams> {
  GetContactsUseCase(this._repository);
  final ContactsRepository _repository;

  @override
  Future<Either<Failure, List<Contact>>> call(GetContactsParams params) =>
      _repository.getContacts(onlyOutstanding: params.onlyOutstanding, search: params.search);
}
