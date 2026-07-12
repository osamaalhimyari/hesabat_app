import 'package:dartz/dartz.dart';

import '/core/errors/failures.dart';
import '/features/auth/domain/entities/auth_user.dart';

abstract class SettingsRepository {
  /// PATCH the user's default currency. Returns the fresh [AuthUser] so the
  /// caller can refresh `AuthCubit.state.user`.
  Future<Either<Failure, AuthUser>> updateDefaultCurrency(String code);
}
