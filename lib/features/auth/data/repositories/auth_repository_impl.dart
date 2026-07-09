import 'package:dartz/dartz.dart';

import '/core/errors/exceptions.dart';
import '/core/errors/failures.dart';
import '/core/localization/translation_keys.dart';
import '/logic/auth/token_storage.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote, this._tokens);

  final AuthRemoteDataSource _remote;
  final TokenStorage _tokens;

  @override
  Future<Either<Failure, AuthUser>> login({required String email, required String password}) =>
      _guard(() async {
        final r = await _remote.login(email, password);
        await _tokens.save(r.token);
        return r.user;
      });

  @override
  Future<Either<Failure, AuthUser>> register({
    String? fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) => _guard(() async {
    final r = await _remote.register(
      fullName: fullName,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
    );
    await _tokens.save(r.token);
    return r.user;
  });

  @override
  Future<Either<Failure, AuthUser>> me() => _guard(_remote.me);

  @override
  Future<Either<Failure, Unit>> logout() => _guard(() async {
    try {
      await _remote.logout();
    } catch (_) {
      // Ignore transport errors on logout — always clear the local token.
    }
    await _tokens.clear();
    return unit;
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
    if (e.serverMessage == 'invalid_credentials') {
      return const UnauthorizedFailure(TranslationKeys.invalidCredentials);
    }
    if (e.serverMessage == 'validation_failed' || e.statusCode == 422) {
      return const ValidationFailure(TranslationKeys.validationFailed);
    }
    if (e.statusCode == 401) return const UnauthorizedFailure(TranslationKeys.unauthorized);
    if (e.statusCode == 404) return const NotFoundFailure(TranslationKeys.errorNotFound);
    return ServerFailure(e.message);
  }
}
