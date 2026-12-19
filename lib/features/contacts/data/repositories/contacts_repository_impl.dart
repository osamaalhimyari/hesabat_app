import 'package:dartz/dartz.dart';

import '/core/errors/exceptions.dart';
import '/core/errors/failures.dart';
import '/core/localization/translation_keys.dart';
import '../../domain/entities/contact.dart';
import '../../domain/entities/device_contact.dart';
import '../../domain/entities/import_result.dart';
import '../../domain/repositories/contacts_repository.dart';
import '../datasources/contacts_remote_datasource.dart';

class ContactsRepositoryImpl implements ContactsRepository {
  ContactsRepositoryImpl(this._remote);
  final ContactsRemoteDataSource _remote;

  /// The backend's per-request import cap (`importContactsValidator`).
  static const _importBatchSize = 500;

  @override
  Future<Either<Failure, List<Contact>>> getContacts({bool onlyOutstanding = false, String? search}) =>
      _guard(() => _remote.fetchContacts(onlyOutstanding: onlyOutstanding, search: search));

  @override
  Future<Either<Failure, Contact>> createContact({required String name, String? phone}) =>
      _guard(() => _remote.create(name: name, phone: phone));

  @override
  Future<Either<Failure, Contact>> getContact(int id) => _guard(() => _remote.fetchOne(id));

  @override
  Future<Either<Failure, Contact>> updateContact({required int id, required String name, String? phone}) =>
      _guard(() => _remote.update(id: id, name: name, phone: phone));

  @override
  Future<Either<Failure, Unit>> deleteContact(int id, {bool force = false}) => _guard(() async {
    await _remote.delete(id, force: force);
    return unit;
  });

  @override
  Future<Either<Failure, ImportResult>> importContacts(List<DeviceContact> contacts) => _guard(() async {
    var imported = 0;
    var skipped = 0;
    for (var i = 0; i < contacts.length; i += _importBatchSize) {
      final end = (i + _importBatchSize < contacts.length) ? i + _importBatchSize : contacts.length;
      final batch = contacts.sublist(i, end);
      final r = await _remote.bulkImport(batch);
      imported += r.imported;
      skipped += r.skipped;
    }
    return ImportResult(imported: imported, skipped: skipped);
  });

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
    // The contact still has entries — the UI asks again before forcing.
    if (e.serverMessage == 'contact_has_entries') {
      return const ValidationFailure(TranslationKeys.contactHasEntries);
    }
    if (e.statusCode == 401) return const UnauthorizedFailure(TranslationKeys.unauthorized);
    if (e.statusCode == 404) return const NotFoundFailure(TranslationKeys.errorNotFound);
    if (e.statusCode == 422) return const ValidationFailure(TranslationKeys.validationFailed);
    return ServerFailure(e.message);
  }
}
