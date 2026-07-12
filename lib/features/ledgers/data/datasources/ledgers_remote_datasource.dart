import '/core/config/endpoints.dart';
import '/core/errors/exceptions.dart';
import '/core/network/api_client.dart';
import '../../domain/entities/ledger.dart';
import '../models/ledger_model.dart';

abstract class LedgersRemoteDataSource {
  /// The active ledger for [contactId] in [currency] (the backend creates one
  /// per currency); omit [currency] for the contact's default/first ledger.
  Future<Ledger> fetchCurrent(int contactId, {String? currency});
  Future<List<Ledger>> fetchArchived(int contactId);
  Future<Ledger> create(int contactId);
  Future<Ledger> archive(int ledgerId);
  Future<Ledger> reopen(int ledgerId);
}

class LedgersRemoteDataSourceImpl implements LedgersRemoteDataSource {
  LedgersRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  @override
  Future<Ledger> fetchCurrent(int contactId, {String? currency}) async {
    final res = await _client.get(
      Endpoints.currentLedger(contactId),
      queryParameters: (currency != null && currency.isNotEmpty) ? {'currency': currency} : null,
    );
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    return _parse(res.data);
  }

  @override
  Future<List<Ledger>> fetchArchived(int contactId) async {
    final res = await _client.get(
      Endpoints.contactLedgers(contactId),
      queryParameters: {'status': 'archived'},
    );
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    final data = res.data;
    final list = data is Map<String, dynamic> ? data['ledgers'] : data;
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((m) => LedgerModel.fromJson(Map<String, dynamic>.from(m)))
        .toList(growable: false);
  }

  @override
  Future<Ledger> create(int contactId) async {
    final res = await _client.post(Endpoints.createLedger(contactId), data: const {});
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    return _parse(res.data);
  }

  @override
  Future<Ledger> archive(int ledgerId) async {
    final res = await _client.post(Endpoints.archiveLedger(ledgerId));
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    return _parse(res.data);
  }

  @override
  Future<Ledger> reopen(int ledgerId) async {
    final res = await _client.post(Endpoints.reopenLedger(ledgerId));
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    return _parse(res.data);
  }

  Ledger _parse(dynamic data) {
    final map = Map<String, dynamic>.from(data as Map);
    return LedgerModel.fromJson(Map<String, dynamic>.from(map['ledger'] as Map));
  }
}
