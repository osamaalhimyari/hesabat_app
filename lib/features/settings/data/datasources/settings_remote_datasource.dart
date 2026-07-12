import '/core/config/endpoints.dart';
import '/core/errors/exceptions.dart';
import '/core/network/api_client.dart';
import '/features/auth/data/models/auth_user_model.dart';
import '/features/auth/domain/entities/auth_user.dart';

/// PATCHes the authenticated user's settings. Throws [ServerException]; the
/// repository turns those into [Failure]s.
abstract class SettingsRemoteDataSource {
  Future<AuthUser> updateSettings({String? defaultCurrency, String? fullName});
}

class SettingsRemoteDataSourceImpl implements SettingsRemoteDataSource {
  SettingsRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  @override
  Future<AuthUser> updateSettings({String? defaultCurrency, String? fullName}) async {
    final res = await _client.patch(Endpoints.meSettings, data: {
      'defaultCurrency': ?defaultCurrency,
      'fullName': ?fullName,
    });
    if (!res.success) {
      throw ServerException(
        res.message ?? 'error_request_failed',
        serverMessage: res.message,
      );
    }
    final map = Map<String, dynamic>.from(res.data as Map);
    return AuthUserModel.fromJson(Map<String, dynamic>.from(map['user'] as Map));
  }
}
