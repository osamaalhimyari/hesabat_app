import '/core/config/endpoints.dart';
import '/core/errors/exceptions.dart';
import '/core/network/api_client.dart';
import '../../domain/entities/overview.dart';
import '../models/overview_model.dart';

abstract class DashboardRemoteDataSource {
  Future<Overview> fetch();
}

class DashboardRemoteDataSourceImpl implements DashboardRemoteDataSource {
  DashboardRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  @override
  Future<Overview> fetch() async {
    final res = await _client.get(Endpoints.summary);
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    final data = res.data;
    return OverviewModel.fromJson(data is Map<String, dynamic> ? data : const {});
  }
}
