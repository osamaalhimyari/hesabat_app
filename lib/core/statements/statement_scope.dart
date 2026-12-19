/// Which yearly statement the app is currently looking at.
///
/// A plain process-wide holder (not a cubit) so the data layer can read it
/// without a `BuildContext`: every list/summary request appends [query], and
/// offline caches append [cacheSuffix] so an archived year never overwrites the
/// current year's cached copy. `StatementsCubit` is the only writer.
class StatementScope {
  StatementScope._();

  /// The single instance.
  static final StatementScope I = StatementScope._();

  static const current = 'current';
  static const all = 'all';

  /// `current`, `all`, or a closed statement's id as a string.
  String selection = current;

  /// First day of the open (current) period; null when no year was closed yet.
  DateTime? currentStart;

  bool get isCurrent => selection == current;

  /// True while a closed (archived) year is on screen — it is view-only.
  bool get isArchived => selection != current && selection != all;

  /// Query parameter understood by the API (`?statement=`).
  Map<String, dynamic> get query => {'statement': selection};

  /// Suffix for runtime cache keys; empty for the current year so existing
  /// cached data keeps its key.
  String get cacheSuffix => isCurrent ? '' : '@$selection';

  void reset() {
    selection = current;
    currentStart = null;
  }
}
