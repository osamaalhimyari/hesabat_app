import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '/core/config/app_config.dart';
import '/logic/auth/session_signal.dart';
import '/logic/auth/token_storage.dart';
import '../errors/exceptions.dart';
import 'api_client.dart';
import 'api_response.dart';

/// Dio-backed [ApiClient]. An interceptor attaches the bearer token from
/// [TokenStorage]; a 401 clears the token and notifies [SessionSignal] so the
/// app routes back to login.
class DioApiClient implements ApiClient {
  DioApiClient(this._tokens, this._session, {Dio? dio}) : _dio = dio ?? _buildDio() {
    _dio.interceptors.add(_authInterceptor());
    if (kDebugMode) _dio.interceptors.add(_loggingInterceptor());
  }

  final Dio _dio;
  final TokenStorage _tokens;
  final SessionSignal _session;

  static Dio _buildDio() => Dio(
    BaseOptions(
      baseUrl: AppConfig.baseApiUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    ),
  );

  Interceptor _authInterceptor() => InterceptorsWrapper(
    onRequest: (options, handler) async {
      final token = await _tokens.read();
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    },
    onError: (e, handler) async {
      if (e.response?.statusCode == 401) {
        await _tokens.clear();
        _session.notifyUnauthorized();
      }
      handler.next(e);
    },
  );

  Interceptor _loggingInterceptor() => InterceptorsWrapper(
    onRequest: (o, h) {
      debugPrint('🚀 ${o.method} ${o.uri}');
      h.next(o);
    },
    onResponse: (r, h) {
      debugPrint('✅ ${r.statusCode} ${r.requestOptions.uri}');
      h.next(r);
    },
    onError: (e, h) {
      debugPrint('❌ ${e.type} ${e.requestOptions.uri} | ${e.message}');
      h.next(e);
    },
  );

  // ---- Public API --------------------------------------------------------

  @override
  Future<ApiResponse> get(String path, {Map<String, dynamic>? queryParameters}) =>
      _send(() => _dio.get(path, queryParameters: queryParameters));

  @override
  Future<ApiResponse> post(String path, {Map<String, dynamic>? data, Map<String, dynamic>? queryParameters}) =>
      _send(() => _dio.post(path, data: data, queryParameters: queryParameters));

  @override
  Future<ApiResponse> patch(String path, {Map<String, dynamic>? data, Map<String, dynamic>? queryParameters}) =>
      _send(() => _dio.patch(path, data: data, queryParameters: queryParameters));

  @override
  Future<ApiResponse> delete(String path, {Map<String, dynamic>? data, Map<String, dynamic>? queryParameters}) =>
      _send(() => _dio.delete(path, data: data, queryParameters: queryParameters));

  // ---- Core --------------------------------------------------------------

  Future<ApiResponse> _send(Future<Response<dynamic>> Function() call) async {
    try {
      final r = await call();
      final body = (r.data is Map<String, dynamic>)
          ? r.data as Map<String, dynamic>
          : <String, dynamic>{};
      return ApiResponse(
        success: body['success'] == true,
        message: body['message']?.toString(),
        data: body['data'] ?? body,
        statusCode: r.statusCode ?? 0,
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    } catch (e) {
      throw ServerException('error_unknown', cause: e);
    }
  }

  ServerException _mapDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.cancel:
        return const ServerException('operation_canceled');
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ServerException('error_timeout');
      case DioExceptionType.connectionError:
        return const ServerException('error_no_internet');
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode ?? 0;
        final body = e.response?.data;
        // Controllers signal machine-readable codes via `error`; fall back to
        // the human `message`.
        final serverMsg = (body is Map<String, dynamic>)
            ? (body['error'] ?? body['message'])?.toString()
            : null;
        if (code == 401) {
          return ServerException('unauthorized', statusCode: code, serverMessage: serverMsg);
        }
        if (code == 404) {
          return ServerException('error_not_found', statusCode: code, serverMessage: serverMsg);
        }
        if (code == 422) {
          return ServerException('validation_failed', statusCode: code, serverMessage: serverMsg);
        }
        if (code >= 500) {
          return ServerException('error_server', statusCode: code, serverMessage: serverMsg);
        }
        return ServerException('error_request_failed', statusCode: code, serverMessage: serverMsg);
      default:
        return const ServerException('error_unknown');
    }
  }
}
