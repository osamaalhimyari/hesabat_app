import 'package:dartz/dartz.dart';

import '/core/errors/failures.dart';
import '../entities/auth_user.dart';

abstract class AuthRepository {
  /// Verify credentials, persist the returned token, and return the user.
  Future<Either<Failure, AuthUser>> login({required String email, required String password});

  /// Create an account, persist the returned token, and return the user.
  Future<Either<Failure, AuthUser>> register({
    String? fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  });

  /// The current user (validates the stored token).
  Future<Either<Failure, AuthUser>> me();

  /// Revoke the token server-side and clear it locally.
  Future<Either<Failure, Unit>> logout();
}
