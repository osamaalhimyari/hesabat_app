import 'package:dartz/dartz.dart';

import '/core/errors/exceptions.dart';
import '/core/errors/failures.dart';
import '/core/localization/translation_keys.dart';
import '../../domain/entities/ledger.dart';
import '../../domain/repositories/ledgers_repository.dart';
import '../datasources/ledgers_remote_datasource.dart';

class LedgersRepositoryImpl implements LedgersRepository {
  LedgersRepositoryImpl(this._remote);
  final LedgersRemoteDataSource _remote;

  @override
  Future<Either<Failure, Ledger>> getCurrent(int contactId, {String? currency}) =>
      _guard(() => _remote.fetchCurrent(contactId, currency: currency));

  @override
  Future<Either<Failure, List<Ledger>>> getArchived(int contactId) =>
      _guard(() => _remote.fetchArchived(contactId));

  @override
  Future<Either<Failure, Ledger>> startNew(int contactId) =>
      _guard(() => _remote.create(contactId));

  @override
  Future<Either<Failure, Ledger>> archive(int ledgerId) =>
      _guard(() => _remote.archive(ledgerId));

  @override
  Future<Either<Failure, Ledger>> reopen(int ledgerId) => _guard(() => _remote.reopen(ledgerId));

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
    // Archive is blocked while the contact still holds money for the user.
    if (e.serverMessage == 'held_outstanding') {
      return const ValidationFailure(TranslationKeys.heldOutstanding);
    }
    return ServerFailure(e.message);
  }
}
