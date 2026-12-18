import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/dates.dart';
import '../../../../core/widgets/expense_tile.dart';
import '../../../expenses/data/expense.dart';
import '../../../expenses/presentation/add/add_expense_flow.dart';

/// The expenses behind an answer ("which ones?"), each tappable to open in
/// Confirm for editing. Uses the same row widget as everywhere else, so an
/// expense looks identical in every screen.
class AnswerExpenses extends StatelessWidget {
  const AnswerExpenses({super.key, required this.expenses});

  final List<Expense> expenses;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(height: Gap.l),
        for (final expense in expenses)
          ExpenseTile(
            merchant: expense.merchant,
            amount: expense.amount,
            category: expense.category,
            subtitle: formatLongDate(expense.spentAt),
            dense: true,
            onTap: () => openEditExpenseFlow(context, expense),
          ),
      ],
    );
  }
}
