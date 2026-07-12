import 'package:dartz/dartz.dart';

import '/core/errors/failures.dart';
import '../entities/overview.dart';

abstract class DashboardRepository {
  Future<Either<Failure, Overview>> getOverview();
}
