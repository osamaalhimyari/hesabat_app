import 'package:dartz/dartz.dart';

import '/core/errors/exceptions.dart';
import '/core/errors/failures.dart';
import '/core/localization/translation_keys.dart';
import '../../domain/entities/contact.dart';
import '../../domain/repositories/contacts_repository.dart';
import '../datasources/contacts_remote_datasource.dart';

class ContactsRepositoryImpl implements ContactsRepository {
  ContactsRepositoryImpl(this._remote);
  final ContactsRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<Contact>>> getContacts({bool onlyOutstanding = false, String? search}) =>
      _guard(() => _remote.fetchContacts(onlyOutstanding: onlyOutstanding, search: search));

  @override
  Future<Either<Failure, Contact>> createContact({required String name, String? phone}) =>
      _guard(() => _remote.create(name: name, phone: phone));

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } on ServerException catch (e) {
      return Left(_map(e));
    } catch (_) {
      return const Left(UnknownFailure(TranslationKeys.errorUnknown));
    }
  }

  Failure _map(ServerException e) {
    if (e.statusCode == 401) return const UnauthorizedFailure(TranslationKeys.unauthorized);
    if (e.statusCode == 404) return const NotFoundFailure(TranslationKeys.errorNotFound);
    if (e.statusCode == 422) return const ValidationFailure(TranslationKeys.validationFailed);
    return ServerFailure(e.message);
  }
}
