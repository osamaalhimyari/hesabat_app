import 'package:equatable/equatable.dart';

import 'transaction.dart';

/// A ledger's rows for the statement (year) on screen, plus the balance that
/// was carried into it from earlier years.
class LedgerEntries extends Equatable {
  const LedgerEntries({this.transactions = const [], this.openingMinor = 0});

  final List<Transaction> transactions;

  /// Debt balance before the first row ("previous balance"); 0 for all time.
  final int openingMinor;

  @override
  List<Object?> get props => [transactions, openingMinor];
}
