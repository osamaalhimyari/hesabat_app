import 'package:equatable/equatable.dart';

/// A closed (archived) yearly statement.
class Statement extends Equatable {
  final int id;
  final String name;

  /// First day of the period; null for the very first statement.
  final DateTime? startsOn;

  /// Last day of the period (inclusive).
  final DateTime endsOn;

  const Statement({required this.id, required this.name, this.startsOn, required this.endsOn});

  static Statement fromJson(Map<String, dynamic> j) => Statement(
        id: (j['id'] as num?)?.toInt() ?? 0,
        name: j['name']?.toString() ?? '',
        startsOn: DateTime.tryParse(j['startsOn']?.toString() ?? ''),
        endsOn: DateTime.tryParse(j['endsOn']?.toString() ?? '') ?? DateTime(2000),
      );

  @override
  List<Object?> get props => [id, name, startsOn, endsOn];
}
