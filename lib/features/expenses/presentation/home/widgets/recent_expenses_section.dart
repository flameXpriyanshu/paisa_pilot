import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/router/routes.dart';
import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/dates.dart';
import '../../../../../core/widgets/app_card.dart';
import '../../../../../core/widgets/expense_tile.dart';
import '../../../../../core/widgets/section_header.dart';
import '../../../data/expense.dart';
import '../../add/add_expense_flow.dart';

/// "Recent · See all" and the last few expenses in one card. Tapping a row
/// opens it for editing.
class RecentExpensesSection extends StatelessWidget {
  const RecentExpensesSection({super.key, required this.recent});

  final List<Expense> recent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: Strings.recent,
          actionLabel: Strings.seeAll,
          onAction: () => context.go(Routes.transactions),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: Gap.xs),
          child: Column(
            children: [
              for (final (i, expense) in recent.indexed) ...[
                // Divider starts after the badge, like a native list.
                if (i > 0) const Divider(indent: 76, endIndent: Gap.m),
                ExpenseTile(
                  merchant: expense.merchant,
                  amount: expense.amount,
                  category: expense.category,
                  subtitle:
                      '${expense.category.displayName} · ${formatLongDate(expense.spentAt)}',
                  padding: const EdgeInsets.symmetric(
                    horizontal: Gap.m,
                    vertical: Gap.sm,
                  ),
                  onTap: () => openEditExpenseFlow(context, expense),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
