import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/utils/money.dart';

void main() {
  group('formatRupees', () {
    test('shows whole amounts without decimals', () {
      expect(formatRupees(450), '₹450');
      expect(formatRupees(350.0), '₹350');
    });

    test('shows 2 decimals only when there are some', () {
      expect(formatRupees(450.5), '₹450.50');
      expect(formatRupees(450.05), '₹450.05');
      expect(formatRupees(0.99), '₹0.99');
    });

    test('uses Indian digit grouping (lakhs)', () {
      expect(formatRupees(120000), '₹1,20,000');
      expect(formatRupees(1000000), '₹10,00,000');
      expect(formatRupees(123456.78), '₹1,23,456.78');
    });

    test('a double leftover from arithmetic does not show', () {
      // 0.1 + 0.2 is 0.30000000000000004 in floating point.
      expect(formatRupees(0.1 + 0.2), '₹0.30');
      expect(formatRupees(449.99999999), '₹450');
    });
  });

  group('parseRupees', () {
    test('parses whole and decimal amounts', () {
      expect(parseRupees('450'), 450.0);
      expect(parseRupees('450.5'), 450.5);
      expect(parseRupees('450.05'), 450.05);
      expect(parseRupees('1,200.00'), 1200.0);
      expect(parseRupees('₹ 99'), 99.0);
      expect(parseRupees('1000000'), 1000000.0);
    });

    test('accepts a trailing point while the user is still typing', () {
      expect(parseRupees('450.'), 450.0);
    });

    test('rejects more than 2 decimals and non-numbers', () {
      expect(parseRupees('450.555'), isNull);
      expect(parseRupees('1.234'), isNull);
      expect(parseRupees('abc'), isNull);
      expect(parseRupees(''), isNull);
      expect(parseRupees('-5'), isNull);
      expect(parseRupees('1e3'), isNull);
    });
  });

  group('rupeesToInputText', () {
    test('drops decimals for whole amounts', () {
      expect(rupeesToInputText(450), '450');
      expect(rupeesToInputText(1000000), '1000000');
    });

    test('always shows 2 decimals otherwise', () {
      expect(rupeesToInputText(450.5), '450.50');
      expect(rupeesToInputText(450.05), '450.05');
    });

    test('round-trips through parseRupees', () {
      for (final amount in [1.0, 99.99, 1234.56, 1000000.0]) {
        expect(parseRupees(rupeesToInputText(amount)), amount);
      }
    });
  });

  test('roundRupees keeps 2 decimals', () {
    expect(roundRupees(100.1 + 200.2), 300.3);
    expect(roundRupees(100.3 - 100.1), 0.2);
  });
}
