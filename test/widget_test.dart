import 'package:flutter_test/flutter_test.dart';
import 'package:hesabat_app/core/utils/money_formatter.dart';

void main() {
  group('MoneyFormatter', () {
    test('formats 2-decimal currencies', () {
      expect(MoneyFormatter.format(90000, 'USD'), '900.00');
      expect(MoneyFormatter.format(1250, 'USD'), '12.50');
      expect(MoneyFormatter.format(0, 'USD'), '0.00');
    });

    test('formats negatives with a leading sign', () {
      expect(MoneyFormatter.format(-110000, 'USD'), '-1100.00');
    });

    test('respects zero-decimal currencies', () {
      expect(MoneyFormatter.format(1500, 'JPY'), '1500');
    });

    test('respects three-decimal currencies', () {
      expect(MoneyFormatter.format(1234, 'KWD'), '1.234');
    });

    test('appends the currency code', () {
      expect(MoneyFormatter.formatWithCurrency(90000, 'usd'), '900.00 USD');
    });
  });
}
