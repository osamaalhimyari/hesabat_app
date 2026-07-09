import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/auth_user.dart';
import '../repositories/auth_repository.dart';

class RegisterParams extends Equatable {
  final String? fullName;
  final String email;
  final String password;
  final String passwordConfirmation;
  const RegisterParams({
    this.fullName,
    required this.email,
    required this.password,
    required this.passwordConfirmation,
  });
  @override
  List<Object?> get props => [fullName, email, password, passwordConfirmation];
}

class RegisterUseCase extends UseCase<AuthUser, RegisterParams> {
  RegisterUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, AuthUser>> call(RegisterParams params) => _repository.register(
    fullName: params.fullName,
    email: params.email,
    password: params.password,
    passwordConfirmation: params.passwordConfirmation,
  );
}
