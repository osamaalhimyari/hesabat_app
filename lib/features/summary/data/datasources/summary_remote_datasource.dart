import '/core/config/endpoints.dart';
import '/core/errors/exceptions.dart';
import '/core/network/api_client.dart';
import '/core/statements/statement_scope.dart';
import '../../domain/entities/currency_summary.dart';
import '../models/currency_summary_model.dart';

abstract class SummaryRemoteDataSource {
  Future<List<CurrencySummary>> fetchForContact(int contactId);
}

class SummaryRemoteDataSourceImpl implements SummaryRemoteDataSource {
  SummaryRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  @override
  Future<List<CurrencySummary>> fetchForContact(int contactId) async {
    final res = await _client.get(
      Endpoints.contactSummary(contactId),
      queryParameters: StatementScope.I.query,
    );
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    final data = res.data;
    final list = data is Map<String, dynamic> ? data['summary'] : data;
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((m) => CurrencySummaryModel.fromJson(Map<String, dynamic>.from(m)))
        .toList(growable: false);
  }
}
