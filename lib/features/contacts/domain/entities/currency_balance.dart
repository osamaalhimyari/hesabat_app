import 'package:equatable/equatable.dart';

/// A signed balance in one currency (minor units). Positive = the contact owes
/// the user; negative = the user owes the contact.
class CurrencyBalance extends Equatable {
  final String currency;
  final int balanceMinor;

  const CurrencyBalance({required this.currency, required this.balanceMinor});

  bool get owedToUser => balanceMinor > 0;
  bool get owedByUser => balanceMinor < 0;

  @override
  List<Object?> get props => [currency, balanceMinor];
}
