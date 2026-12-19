import '/core/config/endpoints.dart';
import '/core/errors/exceptions.dart';
import '/core/network/api_client.dart';
import '/core/statements/statement_scope.dart';
import '../../domain/entities/ledger_entries.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/transaction_type.dart';
import '../models/transaction_model.dart';

abstract class TransactionsRemoteDataSource {
  Future<LedgerEntries> fetchByLedger(int ledgerId);
  Future<List<Transaction>> fetchFeed({int page});
  Future<Transaction> create({
    required int ledgerId,
    required TxType type,
    required String amount,
    required String occurredAt,
    String? note,
    String? currency,
    int? categoryId,
  });

  /// General "Add entry": optional [contactId] links a person (required for the
  /// four debt types, informational for receipt/expense).
  Future<Transaction> createGeneral({
    required TxType type,
    required String amount,
    required String occurredAt,
    String? note,
    String? currency,
    int? contactId,
    int? categoryId,
  });
  Future<Transaction> update({
    required int id,
    TxType? type,
    String? amount,
    String? occurredAt,
    String? note,
    String? currency,
    int? categoryId,
    bool clearCategory,
  });
  Future<void> delete(int id);
}

class TransactionsRemoteDataSourceImpl implements TransactionsRemoteDataSource {
  TransactionsRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  @override
  Future<LedgerEntries> fetchByLedger(int ledgerId) async {
    final res = await _client.get(
      Endpoints.ledgerTransactions(ledgerId),
      queryParameters: StatementScope.I.query,
    );
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    final data = res.data;
    final list = data is Map<String, dynamic> ? data['transactions'] : data;
    // `opening` is absent on servers that predate yearly statements → 0.
    final opening = data is Map<String, dynamic> ? data['opening'] : null;
    return LedgerEntries(
      transactions: list is List
          ? list
              .whereType<Map>()
              .map((m) => TransactionModel.fromJson(Map<String, dynamic>.from(m)))
              .toList(growable: false)
          : const [],
      openingMinor: opening is Map ? (opening['balanceMinor'] as num?)?.toInt() ?? 0 : 0,
    );
  }

  @override
  Future<List<Transaction>> fetchFeed({int page = 1}) async {
    final res = await _client.get(
      Endpoints.transactions,
      queryParameters: {'page': page, ...StatementScope.I.query},
    );
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    final data = res.data;
    final list = data is Map<String, dynamic> ? data['transactions'] : data;
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((m) => TransactionModel.fromJson(Map<String, dynamic>.from(m)))
        .toList(growable: false);
  }

  @override
  Future<Transaction> create({
    required int ledgerId,
    required TxType type,
    required String amount,
    required String occurredAt,
    String? note,
    String? currency,
    int? categoryId,
  }) async {
    final res = await _client.post(Endpoints.ledgerTransactions(ledgerId), data: {
      'type': type.apiValue,
      'amount': amount,
      'occurredAt': occurredAt,
      if (note != null && note.isNotEmpty) 'note': note,
      if (currency != null && currency.isNotEmpty) 'currency': currency,
      'categoryId': ?categoryId,
    });
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    return _parse(res.data);
  }

  @override
  Future<Transaction> createGeneral({
    required TxType type,
    required String amount,
    required String occurredAt,
    String? note,
    String? currency,
    int? contactId,
    int? categoryId,
  }) async {
    final res = await _client.post(Endpoints.transactions, data: {
      'type': type.apiValue,
      'amount': amount,
      'occurredAt': occurredAt,
      if (note != null && note.isNotEmpty) 'note': note,
      if (currency != null && currency.isNotEmpty) 'currency': currency,
      'contactId': ?contactId,
      'categoryId': ?categoryId,
    });
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    return _parse(res.data);
  }

  @override
  Future<Transaction> update({
    required int id,
    TxType? type,
    String? amount,
    String? occurredAt,
    String? note,
    String? currency,
    int? categoryId,
    bool clearCategory = false,
  }) async {
    final res = await _client.patch(Endpoints.transaction(id), data: {
      'type': ?type?.apiValue,
      'amount': ?amount,
      'occurredAt': ?occurredAt,
      'note': ?note,
      'currency': ?currency,
      // Send explicit null to clear, the chosen id to set, omit to leave as-is.
      if (clearCategory) 'categoryId': null,
      if (!clearCategory) 'categoryId': ?categoryId,
    });
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    return _parse(res.data);
  }

  @override
  Future<void> delete(int id) async {
    final res = await _client.delete(Endpoints.transaction(id));
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
  }

  Transaction _parse(dynamic data) {
    final map = Map<String, dynamic>.from(data as Map);
    return TransactionModel.fromJson(Map<String, dynamic>.from(map['transaction'] as Map));
  }
}
