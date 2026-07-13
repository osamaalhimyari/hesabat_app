import 'package:equatable/equatable.dart';

/// One per-currency figure in the dashboard overview.
class CurrencyAmount extends Equatable {
  final String currency;
  final int minor;
  const CurrencyAmount({required this.currency, required this.minor});

  Map<String, dynamic> toJson() => {'currency': currency, 'minor': minor};

  static CurrencyAmount fromJson(Map<String, dynamic> j) => CurrencyAmount(
        currency: j['currency']?.toString() ?? 'USD',
        minor: (j['minor'] as num?)?.toInt() ?? 0,
      );

  @override
  List<Object?> get props => [currency, minor];
}

/// The Home dashboard figures: personal cash wallet + total to-pay/to-receive
/// debts, per currency. When the user holds more than one currency, the UI
/// renders one card per entry in [currencies] (default currency first).
class Overview extends Equatable {
  final String defaultCurrency;
  final List<CurrencyAmount> cash;
  final List<CurrencyAmount> toPay;
  final List<CurrencyAmount> toReceive;

  /// The user's own money kept with contacts (custody/أمانة), per currency.
  final List<CurrencyAmount> held;

  /// Net worth per currency = cash + owed-to-me − I-owe + held. Sent by the
  /// backend, but also derivable, so [netWorthFor] falls back to a compute.
  final List<CurrencyAmount> netWorth;

  const Overview({
    required this.defaultCurrency,
    this.cash = const [],
    this.toPay = const [],
    this.toReceive = const [],
    this.held = const [],
    this.netWorth = const [],
  });

  int _pick(List<CurrencyAmount> list, String currency) {
    for (final a in list) {
      if (a.currency.toUpperCase() == currency.toUpperCase()) return a.minor;
    }
    return 0;
  }

  int cashFor(String currency) => _pick(cash, currency);
  int toPayFor(String currency) => _pick(toPay, currency);
  int toReceiveFor(String currency) => _pick(toReceive, currency);
  int heldFor(String currency) => _pick(held, currency);

  /// Net worth for [currency]. Uses the server figure when present; otherwise
  /// derives it so stale caches (pre-netWorth) still render sensibly.
  int netWorthFor(String currency) {
    for (final a in netWorth) {
      if (a.currency.toUpperCase() == currency.toUpperCase()) return a.minor;
    }
    return cashFor(currency) + toReceiveFor(currency) - toPayFor(currency) + heldFor(currency);
  }

  /// Every currency with any figure, default currency first, then alphabetical.
  List<String> get currencies {
    final set = <String>{};
    for (final a in [...cash, ...toPay, ...toReceive, ...held, ...netWorth]) {
      set.add(a.currency.toUpperCase());
    }
    final def = defaultCurrency.toUpperCase();
    final rest = (set.toList()..sort())..remove(def);
    return [if (set.contains(def) || set.isEmpty) def, ...rest];
  }

  Map<String, dynamic> toJson() => {
        'defaultCurrency': defaultCurrency,
        'cash': cash.map((e) => e.toJson()).toList(),
        'toPay': toPay.map((e) => e.toJson()).toList(),
        'toReceive': toReceive.map((e) => e.toJson()).toList(),
        'held': held.map((e) => e.toJson()).toList(),
        'netWorth': netWorth.map((e) => e.toJson()).toList(),
      };

  static Overview fromJson(Map<String, dynamic> j) {
    List<CurrencyAmount> list(dynamic v) => v is List
        ? v.whereType<Map>().map((m) => CurrencyAmount.fromJson(Map<String, dynamic>.from(m))).toList()
        : const [];
    return Overview(
      defaultCurrency: j['defaultCurrency']?.toString() ?? 'USD',
      cash: list(j['cash']),
      toPay: list(j['toPay']),
      toReceive: list(j['toReceive']),
      // Missing in caches written before the custody feature — defaults empty.
      held: list(j['held']),
      netWorth: list(j['netWorth']),
    );
  }

  @override
  List<Object?> get props => [defaultCurrency, cash, toPay, toReceive, held, netWorth];
}
