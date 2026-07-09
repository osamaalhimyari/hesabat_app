import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/auth_user.dart';
import '../repositories/auth_repository.dart';

class GetMeUseCase extends UseCase<AuthUser, NoParams> {
  GetMeUseCase(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, AuthUser>> call(NoParams params) => _repository.me();
}
