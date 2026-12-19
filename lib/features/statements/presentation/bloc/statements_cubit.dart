import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/statements/statement_scope.dart';
import '../../data/statements_repository.dart';
import '../../domain/entities/statement.dart';

class StatementsState extends Equatable {
  const StatementsState({
    this.statements = const [],
    this.selection = StatementScope.current,
    this.currentStart,
    this.busy = false,
  });

  /// Closed years, newest first.
  final List<Statement> statements;

  /// `current`, `all`, or a closed statement's id as a string.
  final String selection;
  final DateTime? currentStart;

  /// A close / reopen request is in flight.
  final bool busy;

  bool get hasYears => statements.isNotEmpty;
  bool get isArchived => selection != StatementScope.current && selection != StatementScope.all;

  /// The closed statement on screen, if one is selected.
  Statement? get selected {
    for (final s in statements) {
      if ('${s.id}' == selection) return s;
    }
    return null;
  }

  StatementsState copyWith({
    List<Statement>? statements,
    String? selection,
    DateTime? currentStart,
    bool clearCurrentStart = false,
    bool? busy,
  }) => StatementsState(
        statements: statements ?? this.statements,
        selection: selection ?? this.selection,
        currentStart: clearCurrentStart ? null : (currentStart ?? this.currentStart),
        busy: busy ?? this.busy,
      );

  @override
  List<Object?> get props => [statements, selection, currentStart, busy];
}

/// App-wide owner of the yearly statements and of which one is on screen. It
/// mirrors every change into [StatementScope], which the data layer reads.
///
/// The selection is deliberately not persisted: the app always opens on the
/// current year.
class StatementsCubit extends Cubit<StatementsState> {
  StatementsCubit(this._repository) : super(const StatementsState());

  final StatementsRepository _repository;

  /// Refresh the list of closed years. A failure (offline, or a server that
  /// predates statements) is silent: the app simply behaves as "no years yet".
  Future<void> load() async {
    final res = await _repository.fetch();
    res.fold((_) {}, (snap) {
      final stillThere = state.selection == StatementScope.current ||
          state.selection == StatementScope.all ||
          snap.statements.any((s) => '${s.id}' == state.selection);
      _emit(state.copyWith(
        statements: snap.statements,
        currentStart: snap.currentStart,
        clearCurrentStart: snap.currentStart == null,
        selection: stillThere ? state.selection : StatementScope.current,
      ));
    });
  }

  void select(String selection) {
    if (selection != state.selection) _emit(state.copyWith(selection: selection));
  }

  /// Close the current year. Returns null on success, else a translation key.
  Future<String?> closeYear({required String name, required String endsOn}) async {
    _emit(state.copyWith(busy: true));
    final res = await _repository.close(name: name, endsOn: endsOn);
    final error = res.fold((f) => f.message, (_) => null);
    if (error == null) {
      // A new year just started — that is what the user wants to see next.
      _emit(state.copyWith(selection: StatementScope.current));
      await load();
    }
    _emit(state.copyWith(busy: false));
    return error;
  }

  /// Reopen the latest closed year. Returns null on success, else a key.
  Future<String?> reopen(int id) async {
    _emit(state.copyWith(busy: true));
    final res = await _repository.reopen(id);
    final error = res.fold((f) => f.message, (_) => null);
    if (error == null) {
      _emit(state.copyWith(selection: StatementScope.current));
      await load();
    }
    _emit(state.copyWith(busy: false));
    return error;
  }

  /// Forget everything (sign-out / another user signing in).
  void reset() => _emit(const StatementsState());

  void _emit(StatementsState next) {
    StatementScope.I
      ..selection = next.selection
      ..currentStart = next.currentStart;
    emit(next);
  }
}
