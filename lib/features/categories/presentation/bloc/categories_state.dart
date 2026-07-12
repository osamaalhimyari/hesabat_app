import 'package:equatable/equatable.dart';

import '../../domain/entities/category.dart';

enum CategoriesStatus { initial, loading, success, failure }

class CategoriesState extends Equatable {
  const CategoriesState({
    this.status = CategoriesStatus.initial,
    this.categories = const [],
    this.errorKey,
  });

  final CategoriesStatus status;
  final List<Category> categories;
  final String? errorKey;

  CategoriesState copyWith({
    CategoriesStatus? status,
    List<Category>? categories,
    String? errorKey,
    bool clearError = false,
  }) {
    return CategoriesState(
      status: status ?? this.status,
      categories: categories ?? this.categories,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
    );
  }

  @override
  List<Object?> get props => [status, categories, errorKey];
}
