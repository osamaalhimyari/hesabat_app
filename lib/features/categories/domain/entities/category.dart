import 'package:equatable/equatable.dart';

/// A user-managed transaction tag (e.g. salary, gift, rent).
class Category extends Equatable {
  final int id;
  final String name;

  const Category({required this.id, required this.name});

  @override
  List<Object?> get props => [id, name];
}
