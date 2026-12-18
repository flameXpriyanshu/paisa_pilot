import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/core/models/payment_mode.dart';
import 'package:paisa_pilot/features/expenses/data/expense.dart';

/// An expense exactly as docs/API.md shows it, with [amount] swapped in.
Map<String, dynamic> expenseJson(num amount) => {
  'id': 'e1',
  'amount': amount,
  'merchant': 'Swiggy',
  'category': 'Food',
  'payment_mode': 'UPI',
  'spent_at': '2026-12-15',
  'note': null,
  'source': 'text',
  'ai_confidence': 0.92,
  'created_at': '2026-12-15T13:05:11.120Z',
  'updated_at': '2026-12-15T13:05:11.120Z',
};

void main() {
  group('Expense.fromJson', () {
    test('reads a whole amount sent as an int', () {
      final expense = Expense.fromJson(expenseJson(350));
      expect(expense.amount, 350.0);
      expect(expense.category, ExpenseCategory.food);
      expect(expense.paymentMode, PaymentMode.upi);
      expect(expense.spentAt, DateTime(2026, 12, 15));
    });

    test('reads amounts with decimals and whole doubles', () {
      expect(Expense.fromJson(expenseJson(450.5)).amount, 450.5);
      expect(Expense.fromJson(expenseJson(350.0)).amount, 350.0);
    });
  });

  group('ExpenseDraft', () {
    final draft = ExpenseDraft(
      amount: 450.5,
      merchant: 'Swiggy',
      category: ExpenseCategory.food,
      paymentMode: PaymentMode.upi,
      spentAt: DateTime(2026, 12, 15),
      source: ExpenseSource.text,
      aiConfidence: 0.92,
    );

    test('sends the amount in rupees under "amount"', () {
      final json = draft.toCreateJson();
      expect(json['amount'], 450.5);
      expect(json['spent_at'], '2026-12-15');
      expect(json['source'], 'text');
    });

    test('an update sends the same fields without source or confidence', () {
      final json = draft.toUpdateJson();
      expect(json['amount'], 450.5);
      expect(json.containsKey('source'), isFalse);
      expect(json.containsKey('ai_confidence'), isFalse);
    });
  });

  test('MonthSummary.fromJson reads rupee totals and the change', () {
    final summary = MonthSummary.fromJson({
      'month': '2026-12',
      'total': 12400,
      'last_month_total': 14700.5,
      'expense_count': 23,
      'top_categories': [
        {'category': 'Food', 'total': 4750},
        {'category': 'Transport', 'total': 2600.5},
      ],
    });
    expect(summary.month, DateTime(2026, 12));
    expect(summary.total, 12400.0);
    expect(summary.lastMonthTotal, 14700.5);
    expect(summary.change, -2300.5);
    expect(summary.topCategories, const [
      CategoryTotal(category: ExpenseCategory.food, total: 4750),
      CategoryTotal(category: ExpenseCategory.transport, total: 2600.5),
    ]);
  });

  test('MonthSummary.change hides double leftovers', () {
    // 100.3 - 100.1 is 0.20000000000000284 in floating point.
    final summary = MonthSummary(
      month: DateTime(2026, 12),
      total: 100.3,
      lastMonthTotal: 100.1,
      expenseCount: 1,
      topCategories: const [],
    );
    expect(summary.change, 0.2);
  });

  test('ExtractionResult.fromJson reads the amount in rupees', () {
    final result = ExtractionResult.fromJson({
      'extracted': true,
      'amount': 250,
      'merchant': 'Auto rickshaw',
      'spent_at': '2026-12-17',
      'category': 'Transport',
      'payment_mode': 'Cash',
      'confidence': {'amount': 0.95},
    });
    expect(result.amount, 250.0);
    expect(result.confidence['amount'], 0.95);

    final failed = ExtractionResult.fromJson({
      'extracted': false,
      'amount': null,
      'confidence': {'amount': 0},
    });
    expect(failed.amount, isNull);
  });
}
