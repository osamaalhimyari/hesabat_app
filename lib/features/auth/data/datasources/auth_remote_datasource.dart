import '/core/config/endpoints.dart';
import '/core/errors/exceptions.dart';
import '/core/network/api_client.dart';
import '../../domain/entities/auth_user.dart';
import '../models/auth_user_model.dart';

/// Reads/writes auth over the JSON API. Throws [ServerException]; the repository
/// turns those into [Failure]s and persists the token.
abstract class AuthRemoteDataSource {
  Future<({AuthUser user, String token})> login(String email, String password);
  Future<({AuthUser user, String token})> register({
    String? fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  });
  Future<AuthUser> me();
  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  @override
  Future<({AuthUser user, String token})> login(String email, String password) async {
    final res = await _client.post(Endpoints.login, data: {'email': email, 'password': password});
    if (!res.success) throw ServerException(res.message ?? 'error_unknown', serverMessage: res.message);
    return _parseAuth(res.data);
  }

  @override
  Future<({AuthUser user, String token})> register({
    String? fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final res = await _client.post(Endpoints.register, data: {
      if (fullName != null && fullName.isNotEmpty) 'fullName': fullName,
      'email': email,
      'password': password,
      'passwordConfirmation': passwordConfirmation,
    });
    if (!res.success) throw ServerException(res.message ?? 'error_unknown', serverMessage: res.message);
    return _parseAuth(res.data);
  }

  @override
  Future<AuthUser> me() async {
    final res = await _client.get(Endpoints.me);
    if (!res.success) throw ServerException(res.message ?? 'unauthorized', serverMessage: res.message);
    final data = Map<String, dynamic>.from(res.data as Map);
    return AuthUserModel.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  @override
  Future<void> logout() async {
    // Best-effort revoke; the repository clears the local token regardless.
    await _client.post(Endpoints.logout);
  }

  ({AuthUser user, String token}) _parseAuth(dynamic data) {
    final map = Map<String, dynamic>.from(data as Map);
    return (
      user: AuthUserModel.fromJson(Map<String, dynamic>.from(map['user'] as Map)),
      token: map['token'].toString(),
    );
  }
}
