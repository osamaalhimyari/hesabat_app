import 'package:dartz/dartz.dart';

import '/core/errors/exceptions.dart';
import '/core/errors/failures.dart';
import '/core/localization/translation_keys.dart';
import '../../domain/entities/ledger_entries.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/repositories/transactions_repository.dart';
import '../datasources/transactions_remote_datasource.dart';

class TransactionsRepositoryImpl implements TransactionsRepository {
  TransactionsRepositoryImpl(this._remote);
  final TransactionsRemoteDataSource _remote;

  @override
  Future<Either<Failure, LedgerEntries>> getByLedger(int ledgerId) =>
      _guard(() => _remote.fetchByLedger(ledgerId));

  @override
  Future<Either<Failure, List<Transaction>>> getFeed({int page = 1}) =>
      _guard(() => _remote.fetchFeed(page: page));

  @override
  Future<Either<Failure, Transaction>> create({
    required int ledgerId,
    required TxType type,
    required String amount,
    required String occurredAt,
    String? note,
    String? currency,
    int? categoryId,
  }) => _guard(() => _remote.create(
    ledgerId: ledgerId,
    type: type,
    amount: amount,
    occurredAt: occurredAt,
    note: note,
    currency: currency,
    categoryId: categoryId,
  ));

  @override
  Future<Either<Failure, Transaction>> createGeneral({
    required TxType type,
    required String amount,
    required String occurredAt,
    String? note,
    String? currency,
    int? contactId,
    int? categoryId,
  }) => _guard(() => _remote.createGeneral(
    type: type,
    amount: amount,
    occurredAt: occurredAt,
    note: note,
    currency: currency,
    contactId: contactId,
    categoryId: categoryId,
  ));

  @override
  Future<Either<Failure, Transaction>> update({
    required int id,
    TxType? type,
    String? amount,
    String? occurredAt,
    String? note,
    String? currency,
    int? categoryId,
    bool clearCategory = false,
  }) => _guard(() => _remote.update(
    id: id,
    type: type,
    amount: amount,
    occurredAt: occurredAt,
    note: note,
    currency: currency,
    categoryId: categoryId,
    clearCategory: clearCategory,
  ));

  @override
  Future<Either<Failure, Unit>> delete(int id) => _guard(() async {
    await _remote.delete(id);
    return unit;
  });

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } on ServerException catch (e) {
      return Left(_map(e));
    } catch (_) {
      return const Left(UnknownFailure(TranslationKeys.errorUnknown));
    }
  }

  /// Server error codes we surface with a dedicated message.
  static const _knownCodes = {
    'repayment_exceeds_debt': TranslationKeys.repaymentExceedsDebt,
    'contact_required': TranslationKeys.contactRequired,
    'insufficient_held': TranslationKeys.insufficientHeld,
    'category_not_found': TranslationKeys.errorNotFound,
    'period_closed': TranslationKeys.periodClosed,
  };

  Failure _map(ServerException e) {
    if (e.statusCode == 401) return const UnauthorizedFailure(TranslationKeys.unauthorized);
    if (e.statusCode == 404) return const NotFoundFailure(TranslationKeys.errorNotFound);
    if (e.statusCode == 422) {
      final key = _knownCodes[e.serverMessage];
      return ValidationFailure(key ?? TranslationKeys.validationFailed);
    }
    return ServerFailure(e.message);
  }
}
