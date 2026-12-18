import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/money.dart';
import '../../../data/expense.dart';
import '../home_formats.dart';
import 'insight_tile.dart';

/// Three quick facts under the hero: daily average, the biggest day, and
/// how many expenses (with the average per expense).
///
/// All three come from the server's summary, so the app never adds money
/// up itself; the per-expense average is display-only and rounded.
class InsightTilesRow extends StatelessWidget {
  const InsightTilesRow({super.key, required this.summary});

  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final highest = summary.highestDay;
    final perExpense = summary.expenseCount == 0
        ? 0.0
        : (summary.total / summary.expenseCount).roundToDouble();

    final tiles = [
      InsightTile(
        icon: Icons.calendar_today_outlined,
        color: context.colors.primary,
        value: formatRupees(summary.dailyAverage.roundToDouble()),
        label: Strings.homeDailyAverage,
        caption: Strings.homeOverDays(summary.daily.length),
      ),
      InsightTile(
        icon: Icons.local_fire_department_outlined,
        color: AppColors.warning,
        value: highest == null ? '—' : formatRupees(highest.total),
        label: Strings.homeHighestDay,
        caption: highest == null ? '—' : shortDate(highest.date),
      ),
      InsightTile(
        icon: Icons.receipt_long_outlined,
        color: context.colors.tertiary,
        value: '${summary.expenseCount}',
        label: Strings.homeExpenses,
        caption: Strings.homePerExpense(formatRupees(perExpense)),
      ),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, tile) in tiles.indexed) ...[
          if (i > 0) const SizedBox(width: Gap.sm),
          Expanded(child: tile),
        ],
      ],
    );
  }
}
