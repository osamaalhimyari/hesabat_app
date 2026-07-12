import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/UseCase/usecase.dart';
import '../../domain/entities/category.dart';
import '../../domain/usecases/create_category_usecase.dart';
import '../../domain/usecases/delete_category_usecase.dart';
import '../../domain/usecases/get_categories_usecase.dart';
import 'categories_state.dart';

class CategoriesCubit extends Cubit<CategoriesState> {
  CategoriesCubit(this._get, this._create, this._delete) : super(const CategoriesState());

  final GetCategoriesUseCase _get;
  final CreateCategoryUseCase _create;
  final DeleteCategoryUseCase _delete;

  Future<void> load() async {
    emit(state.copyWith(status: CategoriesStatus.loading, clearError: true));
    final res = await _get(const NoParams());
    res.fold(
      (f) => emit(state.copyWith(status: CategoriesStatus.failure, errorKey: f.message)),
      (list) => emit(state.copyWith(status: CategoriesStatus.success, categories: list, clearError: true)),
    );
  }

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
        return true;
      },
    );
  }

  Future<void> remove(int id) async {
    final res = await _delete(id);
    res.fold(
      (f) => emit(state.copyWith(status: CategoriesStatus.failure, errorKey: f.message)),
      (_) => emit(state.copyWith(
        status: CategoriesStatus.success,
        categories: state.categories.where((c) => c.id != id).toList(growable: false),
        clearError: true,
      )),
    );
  }

  List<Category> get categories => state.categories;
}
