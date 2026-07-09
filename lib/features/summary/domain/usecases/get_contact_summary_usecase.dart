import 'package:dartz/dartz.dart';

import '/core/UseCase/usecase.dart';
import '/core/errors/failures.dart';
import '../entities/currency_summary.dart';
import '../repositories/summary_repository.dart';

class GetContactSummaryUseCase extends UseCase<List<CurrencySummary>, int> {
  GetContactSummaryUseCase(this._repository);
  final SummaryRepository _repository;

  @override
  Future<Either<Failure, List<CurrencySummary>>> call(int contactId) =>
      _repository.getContactSummary(contactId);
}
