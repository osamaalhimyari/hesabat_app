import '../../domain/entities/overview.dart';

/// Parses the dashboard overview response:
/// `{ overview: { defaultCurrency, cash:[{currency,minor,display}], toPay:[..], toReceive:[..] } }`.
class OverviewModel {
  OverviewModel._();

  static Overview fromJson(Map<String, dynamic> json) {
    final o = json['overview'] is Map ? Map<String, dynamic>.from(json['overview']) : json;
    return Overview(
      defaultCurrency: o['defaultCurrency']?.toString() ?? 'USD',
      cash: _list(o['cash']),
      toPay: _list(o['toPay']),
      toReceive: _list(o['toReceive']),
      held: _list(o['held']),
      netWorth: _list(o['netWorth']),
    );
  }

  static List<CurrencyAmount> _list(dynamic v) {
    if (v is! List) return const [];
    return v.whereType<Map>().map((m) {
      final mm = Map<String, dynamic>.from(m);
      return CurrencyAmount(
        currency: mm['currency']?.toString() ?? 'USD',
        minor: (mm['minor'] as num?)?.toInt() ?? 0,
      );
    }).toList(growable: false);
  }
}
