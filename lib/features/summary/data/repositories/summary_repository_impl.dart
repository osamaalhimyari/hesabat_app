import 'package:dartz/dartz.dart';

import '/core/errors/exceptions.dart';
import '/core/errors/failures.dart';
import '/core/localization/translation_keys.dart';
import '../../domain/entities/currency_summary.dart';
import '../../domain/repositories/summary_repository.dart';
import '../datasources/summary_remote_datasource.dart';

class SummaryRepositoryImpl implements SummaryRepository {
  SummaryRepositoryImpl(this._remote);
  final SummaryRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<CurrencySummary>>> getContactSummary(int contactId) async {
    try {
      return Right(await _remote.fetchForContact(contactId));
    } on ServerException catch (e) {
      if (e.statusCode == 401) return const Left(UnauthorizedFailure(TranslationKeys.unauthorized));
      if (e.statusCode == 404) return const Left(NotFoundFailure(TranslationKeys.errorNotFound));
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure(TranslationKeys.errorUnknown));
    }
  }
}
