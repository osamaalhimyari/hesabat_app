import '../../domain/entities/category.dart';

class CategoryModel {
  CategoryModel._();

  static Category fromJson(Map<String, dynamic> json) => Category(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name']?.toString() ?? '',
      );
}
