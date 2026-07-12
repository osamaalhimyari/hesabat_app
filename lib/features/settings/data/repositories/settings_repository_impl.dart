import 'package:dartz/dartz.dart';

import '/core/errors/exceptions.dart';
import '/core/errors/failures.dart';
import '/core/localization/translation_keys.dart';
import '/features/auth/domain/entities/auth_user.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_remote_datasource.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._remote);
  final SettingsRemoteDataSource _remote;

  @override
  Future<Either<Failure, AuthUser>> updateDefaultCurrency(String code) =>
      _guard(() => _remote.updateSettings(defaultCurrency: code));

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
    if (e.serverMessage == 'unsupported_currency') {
      return const ValidationFailure(TranslationKeys.unsupportedCurrency);
    }
    if (e.statusCode == 401) return const UnauthorizedFailure(TranslationKeys.unauthorized);
    if (e.statusCode == 404) return const NotFoundFailure(TranslationKeys.errorNotFound);
    if (e.statusCode == 422) return const ValidationFailure(TranslationKeys.validationFailed);
    return ServerFailure(e.message);
  }
}
