import 'package:flutter/material.dart';

import '../../../../../core/di/injection.dart';
import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/dates.dart';
import '../../../../../core/widgets/gradient_card.dart';
import '../../../../settings/data/settings_repository.dart';
import '../../../../settings/presentation/widgets/budget_dialog.dart';
import '../../../data/expense.dart';
import 'budget_panel.dart';
import 'change_pill.dart';
import 'count_up_amount.dart';
import 'set_budget_button.dart';

/// The hero: "Spent in December", the month's total counting up in big
/// numbers, how it compares with last month, and the budget (or an offer to
/// set one).
class MonthHeroCard extends StatelessWidget {
  const MonthHeroCard({super.key, required this.summary, this.budget});

  final MonthSummary summary;

  /// Rupees, or null when the user has not set a budget.
  final double? budget;

  /// The same dialog as Settings. Saving it updates SettingsRepository,
  /// which HomeCubit listens to, so the ring appears without a reload.
  void _editBudget(BuildContext context) =>
      showBudgetDialog(context, getIt<SettingsRepository>());

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    // Slightly see-through white for the secondary lines on the gradient.
    final muted = GradientCard.foreground.withValues(alpha: 0.8);
    final budget = this.budget;

    return GradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 18,
                color: muted,
              ),
              const SizedBox(width: Gap.s),
              Text(
                Strings.spentIn(monthName(summary.month)),
                style: text.labelLarge?.copyWith(color: muted),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          // FittedBox: a ₹10,00,000+ month still fits on a small phone.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: CountUpAmount(
              summary.total,
              style: text.displaySmall?.copyWith(fontSize: 40),
              color: GradientCard.foreground,
            ),
          ),
          const SizedBox(height: Gap.m),
          Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.s,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (summary.change != 0) ChangePill(change: summary.change),
              Text(
                Strings.expenseCount(summary.expenseCount),
                style: text.bodyMedium?.copyWith(color: muted),
              ),
            ],
          ),
          const SizedBox(height: Gap.m),
          if (budget != null && budget > 0)
            BudgetPanel(
              summary: summary,
              budget: budget,
              onEdit: () => _editBudget(context),
            )
          else
            SetBudgetButton(onPressed: () => _editBudget(context)),
        ],
      ),
    );
  }
}
