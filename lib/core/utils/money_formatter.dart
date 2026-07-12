/// Formats integer minor units (the backend's money representation) into
/// human strings, mirroring the server's per-currency exponent. The API already
/// sends a `display` string for stored amounts; this is used when the client
/// computes derived values (e.g. a running balance).
class MoneyFormatter {
  MoneyFormatter._();

  static const Map<String, int> _exponents = {
    'JPY': 0, 'KRW': 0, 'VND': 0, 'CLP': 0, 'ISK': 0, 'XOF': 0, 'XAF': 0,
    'BHD': 3, 'KWD': 3, 'OMR': 3, 'JOD': 3, 'TND': 3, 'IQD': 3, 'LYD': 3,
  };

  static int exponent(String currency) => _exponents[currency.toUpperCase()] ?? 2;

  /// e.g. (90000, 'USD') -> "900.00" ; (-1250, 'USD') -> "-12.50".
  static String format(int minor, String currency) {
    final exp = exponent(currency);
    final sign = minor < 0 ? '-' : '';
    final abs = minor.abs();
    if (exp == 0) return '$sign$abs';
    final factor = _pow10(exp);
    final whole = abs ~/ factor;
    final frac = (abs % factor).toString().padLeft(exp, '0');
    return '$sign$whole.$frac';
  }

  /// "900.00 USD".
  static String formatWithCurrency(int minor, String currency) =>
      '${format(minor, currency)} ${currency.toUpperCase()}';

  /// Parse a human amount ("12.50") into integer minor units for [currency].
  /// Returns 0 when the string isn't a number.
  static int toMinor(String amount, String currency) {
    final v = double.tryParse(amount.trim());
    if (v == null) return 0;
    return (v * _pow10(exponent(currency))).round();
  }

  static int _pow10(int e) {
    var r = 1;
    for (var i = 0; i < e; i++) {
      r *= 10;
    }
    return r;
  }
}
