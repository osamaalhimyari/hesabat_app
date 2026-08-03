import 'package:equatable/equatable.dart';

/// A user-managed transaction tag (e.g. salary, gift, rent).
class Category extends Equatable {
  final int id;
  final String name;

  const Category({required this.id, required this.name});

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  static Category fromJson(Map<String, dynamic> j) => Category(
        id: (j['id'] as num?)?.toInt() ?? 0,
        name: j['name']?.toString() ?? '',
      );

  @override
  List<Object?> get props => [id, name];
}
