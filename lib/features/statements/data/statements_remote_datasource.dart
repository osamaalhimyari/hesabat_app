import '/core/errors/exceptions.dart';
import '/core/network/api_client.dart';
import '../domain/entities/statement.dart';

/// The closed years plus where the open one starts.
class StatementsSnapshot {
  const StatementsSnapshot({this.statements = const [], this.currentStart});

  /// Newest first.
  final List<Statement> statements;
  final DateTime? currentStart;
}

abstract class StatementsRemoteDataSource {
  Future<StatementsSnapshot> fetch();

  /// Close the current period up to [endsOn] (`YYYY-MM-DD`) under [name].
  Future<void> close({required String name, required String endsOn});

  /// Reopen the most recent closed statement.
  Future<void> reopen(int id);
}

class StatementsRemoteDataSourceImpl implements StatementsRemoteDataSource {
  StatementsRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  // Kept here rather than in `Endpoints`: that file is git-ignored (it holds
  // the per-machine server address), so paths added there would not ship.
  static const _statements = '/statements';
  static String _statement(int id) => '/statements/$id';

  @override
  Future<StatementsSnapshot> fetch() async {
    final res = await _client.get(_statements);
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    final data = res.data is Map ? Map<String, dynamic>.from(res.data as Map) : const <String, dynamic>{};
    final list = data['statements'];
    final current = data['current'];
    return StatementsSnapshot(
      statements: list is List
          ? list.whereType<Map>().map((m) => Statement.fromJson(Map<String, dynamic>.from(m))).toList()
          : const [],
      currentStart: current is Map ? DateTime.tryParse(current['startsOn']?.toString() ?? '') : null,
    );
  }

  @override
  Future<void> close({required String name, required String endsOn}) async {
    final res = await _client.post(_statements, data: {'name': name, 'endsOn': endsOn});
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
  }

  @override
  Future<void> reopen(int id) async {
    final res = await _client.delete(_statement(id));
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
  }
}
