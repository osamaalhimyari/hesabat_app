import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '/features/auth/domain/entities/auth_user.dart';
import '../repositories/settings_repository.dart';

/// Change the authenticated user's default currency (ISO-4217 code).
class UpdateDefaultCurrencyUseCase extends UseCase<AuthUser, String> {
  UpdateDefaultCurrencyUseCase(this._repository);
  final SettingsRepository _repository;

  @override
  Future<Either<Failure, AuthUser>> call(String code) =>
      _repository.updateDefaultCurrency(code);
}
