import 'package:equatable/equatable.dart';

/// Outcome of a bulk import: how many contacts were created versus skipped
/// (already imported, deduped server-side by `deviceContactId`).
class ImportResult extends Equatable {
  final int imported;
  final int skipped;

  const ImportResult({this.imported = 0, this.skipped = 0});

  @override
  List<Object?> get props => [imported, skipped];
}
