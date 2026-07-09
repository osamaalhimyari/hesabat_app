import 'package:dartz/dartz.dart';

import '/core/errors/failures.dart';
import '../entities/currency_summary.dart';

abstract class SummaryRepository {
  Future<Either<Failure, List<CurrencySummary>>> getContactSummary(int contactId);
}
