import 'package:intl/intl.dart';

/// Money helpers. Amounts are rupees as a `double` (₹450.50 = 450.5), the
/// same number the API sends (see docs/API.md).
///
/// Why a double is safe here: the app only shows amounts and checks the
/// range the user typed. Every value has at most 2 decimals and is at most
/// ₹10,00,000, far inside a double's ~15 exact digits, so formatting it to
/// 2 decimals always gives the right text. All totals are added up on the
/// server with exact decimals (Python `Decimal`, Postgres `NUMERIC`), so
/// floating-point errors never pile up in a sum.

/// Smallest allowed expense: ₹1.
const minAmountRupees = 1.0;

/// Largest allowed expense: ₹10,00,000.
const maxAmountRupees = 1000000.0;

final _wholeRupees = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);
final _rupeesWithDecimals = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

/// True when [amount] has a part after the decimal point, e.g. 450.5.
/// Works in whole hundredths so 449.99999999 counts as a whole ₹450.
bool _hasDecimals(double amount) => (amount * 100).round() % 100 != 0;

/// Rounds to 2 decimals. Use it on the result of any client-side money
/// arithmetic (e.g. a day's total) so the tiny double error never shows.
double roundRupees(double amount) => (amount * 100).round() / 100;

/// Formats rupees with Indian digit grouping: 120000 → ₹1,20,000.
/// Shows decimals only when there are some (450.5 → ₹450.50).
String formatRupees(double amount) => _hasDecimals(amount)
    ? _rupeesWithDecimals.format(amount)
    : _wholeRupees.format(amount);

/// Parses what the user typed in the amount field into rupees.
///
/// Accepts "450", "450.5", "1,200.00" and "₹ 99". Returns null when the text
/// is not a number or has more than 2 decimals ("450.555"), so the user is
/// never charged a rounded amount they didn't type.
double? parseRupees(String text) {
  final cleaned = text.replaceAll(RegExp(r'[₹,\s]'), '');
  final match = RegExp(r'^(\d{1,9})(?:\.(\d{0,2}))?$').firstMatch(cleaned);
  if (match == null) return null;
  // Rebuild as "450.50" so "450." (still being typed) also parses.
  final decimals = (match.group(2) ?? '').padRight(2, '0');
  return double.parse('${match.group(1)}.$decimals');
}

/// Turns rupees into text for an editable amount field: 450.0 → "450",
/// 450.5 → "450.50". No currency symbol or grouping, so it parses back.
String rupeesToInputText(double amount) =>
    _hasDecimals(amount) ? amount.toStringAsFixed(2) : '${amount.round()}';
