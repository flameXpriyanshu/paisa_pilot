import 'package:equatable/equatable.dart';

import '../../../core/models/expense_category.dart';
import '../../../core/models/payment_mode.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/money.dart';

/// How an expense was added. Stored for analytics and the demo story.
enum ExpenseSource {
  text,
  receipt,
  manual;

  static ExpenseSource fromApi(String? value) =>
      values.firstWhere((s) => s.name == value, orElse: () => manual);
}

/// One saved expense, as returned by the API (see docs/API.md).
class Expense extends Equatable {
  const Expense({
    required this.id,
    required this.amount,
    required this.merchant,
    required this.category,
    required this.paymentMode,
    required this.spentAt,
    this.note,
    this.source = ExpenseSource.manual,
    this.aiConfidence,
    this.createdAt,
  });

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
    id: json['id'] as String,
    // Whole amounts can arrive as 350 or 350.0; both are fine as a num.
    amount: (json['amount'] as num).toDouble(),
    merchant: json['merchant'] as String,
    category:
        ExpenseCategory.fromApi(json['category'] as String?) ??
        ExpenseCategory.other,
    paymentMode:
        PaymentMode.fromApi(json['payment_mode'] as String?) ??
        PaymentMode.other,
    spentAt: fromApiDate(json['spent_at'] as String),
    note: json['note'] as String?,
    source: ExpenseSource.fromApi(json['source'] as String?),
    aiConfidence: (json['ai_confidence'] as num?)?.toDouble(),
    createdAt: json['created_at'] == null
        ? null
        : DateTime.parse(json['created_at'] as String),
  );

  final String id;

  /// Rupees, at most 2 decimals: 450.5 is ₹450.50.
  final double amount;
  final String merchant;
  final ExpenseCategory category;
  final PaymentMode paymentMode;
  final DateTime spentAt;
  final String? note;
  final ExpenseSource source;
  final double? aiConfidence;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
    id,
    amount,
    merchant,
    category,
    paymentMode,
    spentAt,
    note,
    source,
    aiConfidence,
    createdAt,
  ];
}

/// The fields the app sends to create or update an expense.
class ExpenseDraft extends Equatable {
  const ExpenseDraft({
    required this.amount,
    required this.merchant,
    required this.category,
    required this.paymentMode,
    required this.spentAt,
    this.note,
    this.source = ExpenseSource.manual,
    this.aiConfidence,
  });

  /// Copies an existing expense, e.g. to undo an edit.
  factory ExpenseDraft.fromExpense(Expense e) => ExpenseDraft(
    amount: e.amount,
    merchant: e.merchant,
    category: e.category,
    paymentMode: e.paymentMode,
    spentAt: e.spentAt,
    note: e.note,
    source: e.source,
    aiConfidence: e.aiConfidence,
  );

  final double amount;
  final String merchant;
  final ExpenseCategory category;
  final PaymentMode paymentMode;
  final DateTime spentAt;
  final String? note;
  final ExpenseSource source;
  final double? aiConfidence;

  /// Body for `POST /expenses`.
  Map<String, dynamic> toCreateJson() => {
    ...toUpdateJson(),
    'source': source.name,
    'ai_confidence': aiConfidence,
  };

  /// Body for `PATCH /expenses/{id}` (source and confidence never change).
  Map<String, dynamic> toUpdateJson() => {
    // A JSON number in rupees. It came from parseRupees, so it prints back
    // as the user typed it ("450.5"), never as 450.49999.
    'amount': amount,
    'merchant': merchant,
    'category': category.label,
    'payment_mode': paymentMode.label,
    'spent_at': toApiDate(spentAt),
    'note': note,
  };

  @override
  List<Object?> get props => [
    amount,
    merchant,
    category,
    paymentMode,
    spentAt,
    note,
    source,
    aiConfidence,
  ];
}

/// One page of `GET /expenses`.
class ExpensePage extends Equatable {
  const ExpensePage({required this.items, required this.hasMore});

  factory ExpensePage.fromJson(Map<String, dynamic> json) => ExpensePage(
    items: (json['items'] as List)
        .map((e) => Expense.fromJson(e as Map<String, dynamic>))
        .toList(),
    hasMore: json['has_more'] as bool,
  );

  final List<Expense> items;
  final bool hasMore;

  @override
  List<Object?> get props => [items, hasMore];
}

class CategoryTotal extends Equatable {
  const CategoryTotal({required this.category, required this.total});

  final ExpenseCategory category;

  /// Rupees, added up by the server.
  final double total;

  @override
  List<Object?> get props => [category, total];
}

/// One day's spending, for the Home bar chart.
class DailyTotal extends Equatable {
  const DailyTotal({required this.date, required this.total});

  /// `{"date": "2026-12-02", "total": 450.5}`.
  factory DailyTotal.fromJson(Map<String, dynamic> json) => DailyTotal(
    date: fromApiDate(json['date'] as String),
    total: (json['total'] as num).toDouble(),
  );

  /// A calendar date (no time).
  final DateTime date;

  /// Rupees, added up by the server. 0 on a day without expenses.
  final double total;

  @override
  List<Object?> get props => [date, total];
}

/// `GET /summary`: this month's total, last month's, the categories and the
/// day-by-day totals. The server adds these up with exact decimals; the app
/// only shows them.
class MonthSummary extends Equatable {
  const MonthSummary({
    required this.month,
    required this.total,
    required this.lastMonthTotal,
    required this.expenseCount,
    required this.topCategories,
    this.categories = const [],
    this.daily = const [],
    this.dailyAverage = 0,
    this.highestDay,
  });

  /// The chart fields (`categories`, `daily`, `daily_average`,
  /// `highest_day`) arrived later, so each one falls back to "nothing" when
  /// an older server leaves it out: the app then simply hides the charts.
  factory MonthSummary.fromJson(Map<String, dynamic> json) {
    final highestDay = json['highest_day'];
    return MonthSummary(
      month: DateTime.parse('${json['month']}-01'),
      total: (json['total'] as num).toDouble(),
      lastMonthTotal: (json['last_month_total'] as num).toDouble(),
      expenseCount: (json['expense_count'] as num).toInt(),
      topCategories: _categoryTotals(json['top_categories']),
      categories: _categoryTotals(json['categories']),
      daily: [
        if (json['daily'] case final List rows)
          for (final row in rows)
            DailyTotal.fromJson(row as Map<String, dynamic>),
      ],
      dailyAverage: (json['daily_average'] as num?)?.toDouble() ?? 0,
      highestDay: highestDay is Map<String, dynamic>
          ? DailyTotal.fromJson(highestDay)
          : null,
    );
  }

  /// Reads `[{category, total}]`; a missing list is an empty one.
  static List<CategoryTotal> _categoryTotals(Object? rows) => [
    if (rows is List)
      for (final row in rows.cast<Map<String, dynamic>>())
        CategoryTotal(
          category:
              ExpenseCategory.fromApi(row['category'] as String?) ??
              ExpenseCategory.other,
          total: (row['total'] as num).toDouble(),
        ),
  ];

  final DateTime month;
  final double total;
  final double lastMonthTotal;
  final int expenseCount;

  /// At most 3 rows, largest first.
  final List<CategoryTotal> topCategories;

  /// Every category with spending this month, largest first. Empty from an
  /// older server.
  final List<CategoryTotal> categories;

  /// One row per day from the 1st up to today. Empty from an older server.
  final List<DailyTotal> daily;

  /// Rupees per day so far this month (0 when [daily] is empty).
  final double dailyAverage;

  /// The day with the most spending, or null when nothing was spent.
  final DailyTotal? highestDay;

  /// Positive when spending went up compared with last month. This is the
  /// one subtraction the app does itself; rounding to 2 decimals stops a
  /// double leftover (e.g. 0.19999999999) from showing or making two equal
  /// months look different.
  double get change => roundRupees(total - lastMonthTotal);

  @override
  List<Object?> get props => [
    month,
    total,
    lastMonthTotal,
    expenseCount,
    topCategories,
    categories,
    daily,
    dailyAverage,
    highestDay,
  ];
}

/// The form fields `POST /extract` fills in. Any field can be null.
class ExtractionResult extends Equatable {
  const ExtractionResult({
    required this.extracted,
    this.amount,
    this.merchant,
    this.spentAt,
    this.category,
    this.paymentMode,
    this.note,
    this.confidence = const {},
  });

  /// What the app uses when the AI failed or took too long.
  static const empty = ExtractionResult(extracted: false);

  factory ExtractionResult.fromJson(Map<String, dynamic> json) {
    final confidence = <String, double>{};
    final raw = json['confidence'];
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value is num) confidence[key as String] = value.toDouble();
      });
    }
    final spentAt = json['spent_at'] as String?;
    return ExtractionResult(
      extracted: json['extracted'] as bool? ?? false,
      amount: (json['amount'] as num?)?.toDouble(),
      merchant: json['merchant'] as String?,
      spentAt: spentAt == null ? null : fromApiDate(spentAt),
      category: ExpenseCategory.fromApi(json['category'] as String?),
      paymentMode: PaymentMode.fromApi(json['payment_mode'] as String?),
      // Older servers don't send `note`; a missing key reads as null.
      note: json['note'] as String?,
      confidence: confidence,
    );
  }

  final bool extracted;
  final double? amount;
  final String? merchant;
  final DateTime? spentAt;
  final ExpenseCategory? category;
  final PaymentMode? paymentMode;

  /// What was bought ("Dal and oil"), in the app's language. Null when the
  /// text only named a merchant ("250 auto rickshaw").
  final String? note;

  /// Keys: amount, merchant, spent_at, category, payment_mode. 0 to 1.
  final Map<String, double> confidence;

  @override
  List<Object?> get props => [
    extracted,
    amount,
    merchant,
    spentAt,
    category,
    paymentMode,
    note,
    confidence,
  ];
}
