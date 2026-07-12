import 'package:equatable/equatable.dart';

/// One per-currency figure in the dashboard overview.
class CurrencyAmount extends Equatable {
  final String currency;
  final int minor;
  const CurrencyAmount({required this.currency, required this.minor});

  @override
  List<Object?> get props => [currency, minor];
}

/// The Home dashboard figures: personal cash wallet + total to-pay/to-receive
/// debts, per currency. The circles show the user's [defaultCurrency].
class Overview extends Equatable {
  final String defaultCurrency;
  final List<CurrencyAmount> cash;
  final List<CurrencyAmount> toPay;
  final List<CurrencyAmount> toReceive;

  const Overview({
    required this.defaultCurrency,
    this.cash = const [],
    this.toPay = const [],
    this.toReceive = const [],
  });

  /// The default-currency amount from [list], or 0 (keeps the label consistent —
  /// we never mix currencies inside one circle).
  int _pick(List<CurrencyAmount> list) {
    for (final a in list) {
      if (a.currency.toUpperCase() == defaultCurrency.toUpperCase()) return a.minor;
    }
    return 0;
  }

  String get currency => defaultCurrency;
  int get cashMinor => _pick(cash);
  int get toPayMinor => _pick(toPay);
  int get toReceiveMinor => _pick(toReceive);

  @override
  List<Object?> get props => [defaultCurrency, cash, toPay, toReceive];
}
