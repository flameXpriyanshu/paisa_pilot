import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/core/models/payment_mode.dart';
import 'package:paisa_pilot/features/auth/data/auth_repository.dart';
import 'package:paisa_pilot/features/chat/data/chat_repository.dart';
import 'package:paisa_pilot/features/expenses/data/expense.dart';
import 'package:paisa_pilot/features/expenses/data/expense_repository.dart';
import 'package:paisa_pilot/features/expenses/data/receipt_text_reader.dart';

class MockExpenseRepository extends Mock implements ExpenseRepository {}

class MockReceiptTextReader extends Mock implements ReceiptTextReader {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockChatRepository extends Mock implements ChatRepository {}

/// A fixed "today" so date rules give the same result on every run.
final today = DateTime(2026, 12, 17);

DateTime fixedClock() => DateTime(2026, 12, 17, 10, 30);

Expense sampleExpense({
  String id = 'e1',
  double amount = 450,
  String merchant = 'Swiggy',
  ExpenseCategory category = ExpenseCategory.food,
  DateTime? spentAt,
}) => Expense(
  id: id,
  amount: amount,
  merchant: merchant,
  category: category,
  paymentMode: PaymentMode.upi,
  spentAt: spentAt ?? today,
  source: ExpenseSource.text,
);

/// mocktail needs a sample value for every type used with `any()`.
void registerFallbacks() {
  registerFallbackValue(ExpenseSource.text);
  registerFallbackValue(
    ExpenseDraft(
      amount: 1,
      merchant: 'x',
      category: ExpenseCategory.other,
      paymentMode: PaymentMode.other,
      spentAt: today,
    ),
  );
  registerFallbackValue(<ChatTurn>[]);
}
