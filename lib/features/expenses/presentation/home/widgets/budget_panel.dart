import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/money.dart';
import '../../../data/expense.dart';
import 'budget_ring.dart';

/// The budget block at the bottom of the hero card: a ring and "₹7,600
/// left of ₹20,000", plus how much that leaves per day. Tap to change it.
///
/// Drawn on a card-coloured panel (like the change pill) so the brand,
/// amber and red ring colours keep their contrast on the teal gradient.
class BudgetPanel extends StatelessWidget {
  const BudgetPanel({
    super.key,
    required this.summary,
    required this.budget,
    required this.onEdit,
  });

  final MonthSummary summary;

  /// Rupees, always more than 0.
  final double budget;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final used = summary.total / budget;
    final left = roundRupees(budget - summary.total);
    final over = left < 0;

    return Material(
      color: context.theme.cardTheme.color ?? context.colors.surface,
      borderRadius: BorderRadius.circular(Corners.card),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Semantics(
          button: true,
          hint: Strings.homeEditBudget,
          child: Padding(
            padding: const EdgeInsets.all(Gap.sm),
            child: Row(
              children: [
                BudgetRing(used: used),
                const SizedBox(width: Gap.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        over
                            ? Strings.homeBudgetOver(formatRupees(-left))
                            : Strings.homeBudgetLeft(
                                formatRupees(left),
                                formatRupees(budget),
                              ),
                        style: text.titleSmall?.copyWith(
                          color: over ? AppColors.error : null,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _detail(left),
                        style: text.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Gap.s),
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "About ₹540 a day for the next 14 days" while there is money left and
  /// the server sent the day-by-day totals; otherwise "62% of ₹20,000 used".
  String _detail(double left) {
    final daysSoFar = summary.daily.length;
    final month = summary.month;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    // Today counts as a day still to spend in.
    final daysLeft = daysInMonth - daysSoFar + 1;
    if (left > 0 && daysSoFar > 0 && daysLeft > 0) {
      final perDay = (left / daysLeft).floorToDouble();
      return Strings.homeBudgetPerDay(formatRupees(perDay), daysLeft);
    }
    return Strings.homeBudgetUsed(
      (summary.total / budget * 100).round(),
      formatRupees(budget),
    );
  }
}
