import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/overview.dart';
import '../repositories/dashboard_repository.dart';

class GetOverviewUseCase extends UseCase<Overview, NoParams> {
  GetOverviewUseCase(this._repository);
  final DashboardRepository _repository;

  @override
  Future<Either<Failure, Overview>> call(NoParams params) => _repository.getOverview();
}
