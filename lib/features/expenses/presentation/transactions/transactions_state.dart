import 'package:equatable/equatable.dart';

import '../../../../core/models/expense_category.dart';
import '../../../../core/utils/dates.dart';
import '../../../../core/utils/money.dart';
import '../../data/expense.dart';

enum TransactionsStatus { loading, ready, failure }

/// Expenses of one calendar day, with the day's total.
class DayGroup extends Equatable {
  const DayGroup({required this.day, required this.items});

  final DateTime day;
  final List<Expense> items;

  /// The day's total in rupees, for the day header only. This is the one
  /// sum the app does itself: the server has no per-day endpoint, and the
  /// day's expenses are already on screen. Rounding to 2 decimals removes
  /// the tiny double leftover (0.1 + 0.2 = 0.30000000000000004).
  double get total => roundRupees(items.fold(0.0, (sum, e) => sum + e.amount));

  @override
  List<Object?> get props => [day, items];
}

class TransactionsState extends Equatable {
  const TransactionsState({
    this.status = TransactionsStatus.loading,
    this.items = const [],
    this.hasMore = false,
    this.loadingMore = false,
    this.query = '',
    this.category,
    this.message,
  });

  final TransactionsStatus status;

  /// Loaded so far, newest first. Grows by 30 as the user scrolls.
  final List<Expense> items;
  final bool hasMore;
  final bool loadingMore;

  /// The search text the current [items] were loaded with.
  final String query;

  /// The category filter, or null for all.
  final ExpenseCategory? category;

  /// Load error (status failure) or a one-off error to show in a snackbar.
  final String? message;

  bool get isFiltered => query.isNotEmpty || category != null;

  /// [items] grouped by day. The list is already sorted by date, so one
  /// pass is enough.
  List<DayGroup> get days {
    final groups = <DayGroup>[];
    for (final expense in items) {
      final day = dateOnly(expense.spentAt);
      if (groups.isEmpty || groups.last.day != day) {
        groups.add(DayGroup(day: day, items: [expense]));
      } else {
        groups.last.items.add(expense);
      }
    }
    return groups;
  }

  TransactionsState copyWith({
    TransactionsStatus? status,
    List<Expense>? items,
    bool? hasMore,
    bool? loadingMore,
    String? query,
    Object? category = _keep,
    Object? message = _keep,
  }) {
    return TransactionsState(
      status: status ?? this.status,
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      query: query ?? this.query,
      category: identical(category, _keep)
          ? this.category
          : category as ExpenseCategory?,
      message: identical(message, _keep) ? this.message : message as String?,
    );
  }

  @override
  List<Object?> get props => [
    status,
    items,
    hasMore,
    loadingMore,
    query,
    category,
    message,
  ];
}

const Object _keep = Object();
