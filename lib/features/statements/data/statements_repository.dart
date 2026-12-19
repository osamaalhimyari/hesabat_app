import 'package:dartz/dartz.dart';

import '/core/errors/exceptions.dart';
import '/core/errors/failures.dart';
import '/core/localization/translation_keys.dart';
import 'statements_remote_datasource.dart';

/// Yearly statements. Maps the API's stable error keys to translation keys.
class StatementsRepository {
  StatementsRepository(this._remote);
  final StatementsRemoteDataSource _remote;

  Future<Either<Failure, StatementsSnapshot>> fetch() => _guard(_remote.fetch);

  Future<Either<Failure, Unit>> close({required String name, required String endsOn}) => _guard(() async {
        await _remote.close(name: name, endsOn: endsOn);
        return unit;
      });

  Future<Either<Failure, Unit>> reopen(int id) => _guard(() async {
        await _remote.reopen(id);
        return unit;
      });

  static const _knownCodes = {
    'statement_empty': TranslationKeys.statementEmpty,
    'statement_overlap': TranslationKeys.statementOverlap,
    'not_latest_statement': TranslationKeys.notLatestStatement,
    'invalid_date': TranslationKeys.invalidDate,
  };

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } on ServerException catch (e) {
      final known = _knownCodes[e.serverMessage];
      if (known != null) return Left(ValidationFailure(known));
      if (e.statusCode == 401) return const Left(UnauthorizedFailure(TranslationKeys.unauthorized));
      if (e.statusCode == 404) return const Left(NotFoundFailure(TranslationKeys.errorNotFound));
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure(TranslationKeys.errorUnknown));
    }
  }
}
