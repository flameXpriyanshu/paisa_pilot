import '../../../../core/models/expense_category.dart';
import '../../../../core/models/payment_mode.dart';
import '../../../../core/strings.dart';
import '../../../../core/utils/dates.dart';
import '../../../../core/utils/money.dart';

/// The fields on the Confirm screen.
enum ExpenseField { amount, merchant, date, category, paymentMode, note }

/// The doc's field rules, checked in the app for instant feedback. The
/// server checks the same rules again because it must never trust the app.
///
/// Returns one message per invalid field; an empty map means valid.
Map<ExpenseField, String> validateExpenseForm({
  required String amountText,
  required String merchant,
  required DateTime spentAt,
  required ExpenseCategory? category,
  required PaymentMode? paymentMode,
  required String note,
  required DateTime today,
}) {
  final errors = <ExpenseField, String>{};

  // ₹1 to ₹10,00,000 inclusive; parseRupees already rejects 3+ decimals.
  final amount = parseRupees(amountText);
  if (amount == null || amount < minAmountRupees || amount > maxAmountRupees) {
    errors[ExpenseField.amount] = Strings.amountInvalid;
  }
  final trimmedMerchant = merchant.trim();
  if (trimmedMerchant.isEmpty || trimmedMerchant.length > 60) {
    errors[ExpenseField.merchant] = Strings.merchantInvalid;
  }
  if (dateOnly(spentAt).isAfter(dateOnly(today))) {
    errors[ExpenseField.date] = Strings.dateInvalid;
  }
  if (category == null) errors[ExpenseField.category] = Strings.categoryInvalid;
  if (paymentMode == null) {
    errors[ExpenseField.paymentMode] = Strings.paymentModeInvalid;
  }
  if (note.trim().length > 200) errors[ExpenseField.note] = Strings.noteTooLong;

  return errors;
}

/// Maps a server error's `field` (e.g. `amount`) to a form field.
ExpenseField? expenseFieldFromApi(String? field) => switch (field) {
  'amount' => ExpenseField.amount,
  'merchant' => ExpenseField.merchant,
  'spent_at' => ExpenseField.date,
  'category' => ExpenseField.category,
  'payment_mode' => ExpenseField.paymentMode,
  'note' => ExpenseField.note,
  _ => null,
};
