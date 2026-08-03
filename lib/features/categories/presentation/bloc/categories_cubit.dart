import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/cache/offline_cache.dart';
import '/core/UseCase/usecase.dart';
import '../../domain/entities/category.dart';
import '../../domain/usecases/create_category_usecase.dart';
import '../../domain/usecases/delete_category_usecase.dart';
import '../../domain/usecases/get_categories_usecase.dart';
import 'categories_state.dart';

/// Owns the user's transaction tags. Cached in [OfflineCache] so the picker
/// still offers the known tags without a connection.
class CategoriesCubit extends Cubit<CategoriesState> {
  CategoriesCubit(this._get, this._create, this._delete, this._cache)
      : super(const CategoriesState());

  final GetCategoriesUseCase _get;
  final CreateCategoryUseCase _create;
  final DeleteCategoryUseCase _delete;
  final OfflineCache _cache;

  Future<void> load() async {
    final cached = _cache
        .readList(OfflineCacheKeys.categories, 'categories')
        .map(Category.fromJson)
        .toList();
    emit(CategoriesState(
      status: CategoriesStatus.loading,
      categories: cached.isEmpty ? state.categories : cached,
    ));

    final res = await _get(const NoParams());
    await res.fold(
      (f) async => emit(state.copyWith(
        status: state.categories.isEmpty ? CategoriesStatus.failure : CategoriesStatus.success,
        errorKey: f.message,
      )),
      (list) async {
        emit(state.copyWith(status: CategoriesStatus.success, categories: list, clearError: true));
        await _persist(list);
      },
    );
  }

  Future<void> _persist(List<Category> categories) => _cache.write(
    OfflineCacheKeys.categories,
    {'categories': categories.map((c) => c.toJson()).toList()},
  );

  /// Loads once if we don't already have data (for on-demand pickers).
  Future<void> ensureLoaded() async {
    if (state.status == CategoriesStatus.initial) await load();
  }

  Future<bool> add(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;
    emit(state.copyWith(clearError: true));
    final res = await _create(trimmed);
    return res.fold(
      (f) {
        emit(state.copyWith(status: CategoriesStatus.failure, errorKey: f.message));
        return false;
      },
      (category) {
        final next = [...state.categories, category]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        emit(state.copyWith(status: CategoriesStatus.success, categories: next, clearError: true));
        _persist(next);
        return true;
      },
    );
  }

  Future<void> remove(int id) async {
    final res = await _delete(id);
    await res.fold(
      (f) async => emit(state.copyWith(status: CategoriesStatus.failure, errorKey: f.message)),
      (_) async {
        final next = state.categories.where((c) => c.id != id).toList(growable: false);
        emit(state.copyWith(
          status: CategoriesStatus.success,
          categories: next,
          clearError: true,
        ));
        await _persist(next);
      },
    );
  }

  List<Category> get categories => state.categories;
}
