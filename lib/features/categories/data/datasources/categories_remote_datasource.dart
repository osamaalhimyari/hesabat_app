import '/core/config/endpoints.dart';
import '/core/errors/exceptions.dart';
import '/core/network/api_client.dart';
import '../../domain/entities/category.dart';
import '../models/category_model.dart';

abstract class CategoriesRemoteDataSource {
  Future<List<Category>> fetchAll();
  Future<Category> create(String name);
  Future<void> delete(int id);
}

class CategoriesRemoteDataSourceImpl implements CategoriesRemoteDataSource {
  CategoriesRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  @override
  Future<List<Category>> fetchAll() async {
    final res = await _client.get(Endpoints.categories);
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    final data = res.data;
    final list = data is Map<String, dynamic> ? data['categories'] : data;
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((m) => CategoryModel.fromJson(Map<String, dynamic>.from(m)))
        .toList(growable: false);
  }

  @override
  Future<Category> create(String name) async {
    final res = await _client.post(Endpoints.categories, data: {'name': name});
    if (!res.success) {
      throw ServerException(res.message ?? 'error_request_failed',
          statusCode: res.statusCode, serverMessage: res.message);
    }
    final data = res.data;
    final map = data is Map<String, dynamic> ? (data['category'] ?? data) : data;
    return CategoryModel.fromJson(Map<String, dynamic>.from(map as Map));
  }

  @override
  Future<void> delete(int id) async {
    final res = await _client.delete(Endpoints.category(id));
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
  }
}
