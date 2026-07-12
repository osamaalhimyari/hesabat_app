import 'package:dartz/dartz.dart';

import '/core/errors/exceptions.dart';
import '/core/errors/failures.dart';
import '/core/localization/translation_keys.dart';
import '../../domain/entities/overview.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../datasources/dashboard_remote_datasource.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl(this._remote);
  final DashboardRemoteDataSource _remote;

  @override
  Future<Either<Failure, Overview>> getOverview() async {
    try {
      return Right(await _remote.fetch());
    } on ServerException catch (e) {
      if (e.statusCode == 401) return const Left(UnauthorizedFailure(TranslationKeys.unauthorized));
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure(TranslationKeys.errorUnknown));
    }
  }
}
