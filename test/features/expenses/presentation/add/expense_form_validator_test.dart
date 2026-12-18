import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/core/models/payment_mode.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/expense_form_validator.dart';

import '../../../../helpers/fixtures.dart';

void main() {
  /// Only the amount changes; every other field is valid.
  Map<ExpenseField, String> validateAmount(String amountText) =>
      validateExpenseForm(
        amountText: amountText,
        merchant: 'Swiggy',
        spentAt: today,
        category: ExpenseCategory.food,
        paymentMode: PaymentMode.upi,
        note: '',
        today: today,
      );

  group('amount', () {
    test('accepts ₹1 to ₹10,00,000 inclusive', () {
      expect(validateAmount('1'), isEmpty);
      expect(validateAmount('450.50'), isEmpty);
      expect(validateAmount('1000000'), isEmpty);
      expect(validateAmount('10,00,000.00'), isEmpty);
    });

    test('rejects amounts outside the range', () {
      for (final text in ['0', '0.99', '1000000.01', '1000001']) {
        expect(validateAmount(text), {
          ExpenseField.amount: Strings.amountInvalid,
        }, reason: text);
      }
    });

    test('rejects more than 2 decimals and non-numbers', () {
      for (final text in ['450.555', '', 'abc', '-5']) {
        expect(validateAmount(text), {
          ExpenseField.amount: Strings.amountInvalid,
        }, reason: text);
      }
    });
  });

  test('maps the server field names to form fields', () {
    expect(expenseFieldFromApi('amount'), ExpenseField.amount);
    expect(expenseFieldFromApi('spent_at'), ExpenseField.date);
    expect(expenseFieldFromApi('payment_mode'), ExpenseField.paymentMode);
    expect(expenseFieldFromApi('unknown'), isNull);
    expect(expenseFieldFromApi(null), isNull);
  });
}
