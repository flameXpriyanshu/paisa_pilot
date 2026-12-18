import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/features/expenses/data/expense.dart';

/// `GET /summary` as an older server sends it: no chart fields.
Map<String, dynamic> _oldSummaryJson() => {
  'month': '2026-12',
  'total': 12400,
  'last_month_total': 14700,
  'expense_count': 23,
  'top_categories': [
    {'category': 'Food', 'total': 4750},
    {'category': 'Transport', 'total': 2600.5},
  ],
};

void main() {
  test('MonthSummary.fromJson reads the chart fields', () {
    final summary = MonthSummary.fromJson({
      ..._oldSummaryJson(),
      'categories': [
        {'category': 'Food', 'total': 4750},
        {'category': 'Transport', 'total': 2600.5},
        {'category': 'Something new', 'total': 10},
      ],
      'daily': [
        {'date': '2026-12-01', 'total': 0},
        {'date': '2026-12-02', 'total': 450.5},
      ],
      'daily_average': 225.25,
      'highest_day': {'date': '2026-12-02', 'total': 450.5},
    });

    expect(summary.categories, const [
      CategoryTotal(category: ExpenseCategory.food, total: 4750),
      CategoryTotal(category: ExpenseCategory.transport, total: 2600.5),
      // An unknown category from a newer server lands in Other.
      CategoryTotal(category: ExpenseCategory.other, total: 10),
    ]);
    expect(summary.daily, [
      DailyTotal(date: DateTime(2026, 12), total: 0),
      DailyTotal(date: DateTime(2026, 12, 2), total: 450.5),
    ]);
    expect(summary.dailyAverage, 225.25);
    expect(
      summary.highestDay,
      DailyTotal(date: DateTime(2026, 12, 2), total: 450.5),
    );
    // The older fields are unchanged.
    expect(summary.total, 12400.0);
    expect(summary.topCategories, hasLength(2));
  });

  test('MonthSummary.fromJson works with an older server', () {
    final summary = MonthSummary.fromJson(_oldSummaryJson());

    expect(summary.categories, isEmpty);
    expect(summary.daily, isEmpty);
    expect(summary.dailyAverage, 0);
    expect(summary.highestDay, isNull);
    expect(summary.expenseCount, 23);
    expect(summary.change, -2300);
  });

  test('MonthSummary.fromJson accepts nulls for the chart fields', () {
    final summary = MonthSummary.fromJson({
      ..._oldSummaryJson(),
      'categories': null,
      'daily': null,
      'daily_average': null,
      // Nothing spent this month.
      'highest_day': null,
    });

    expect(summary.categories, isEmpty);
    expect(summary.daily, isEmpty);
    expect(summary.dailyAverage, 0);
    expect(summary.highestDay, isNull);
  });
}
