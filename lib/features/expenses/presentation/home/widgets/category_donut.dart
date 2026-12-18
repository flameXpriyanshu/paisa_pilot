import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/amount_text.dart';
import '../../../data/expense.dart';
import '../home_formats.dart';

/// A donut of the month's categories in their own colours, with the total
/// (or the touched category) in the middle.
///
/// It sweeps in clockwise from 12 o'clock when it first appears. Touching a
/// slice selects it; touching the hole clears the selection.
class CategoryDonut extends StatelessWidget {
  const CategoryDonut({
    super.key,
    required this.rows,
    required this.total,
    required this.selected,
    required this.onSelected,
    this.size = 176,
  });

  final List<CategoryTotal> rows;

  /// The month's total, shown in the middle when nothing is selected.
  final double total;
  final int? selected;
  final ValueChanged<int?> onSelected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final hole = size * 0.31;
    final thickness = size * 0.15;
    final selected = this.selected;
    final selectedRow = selected == null ? null : rows[selected];
    final rowsTotal = rows.fold(0.0, (sum, row) => sum + row.total);
    final parts = [
      for (final row in rows)
        '${row.category.displayName} ${percentOf(row.total, total)}%',
    ].join(', ');

    return Semantics(
      label: Strings.homeDonutLabel(parts),
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ExcludeSemantics(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Motion.curve,
                builder: (context, t, _) => PieChart(
                  duration: Duration.zero,
                  PieChartData(
                    startDegreeOffset: -90,
                    centerSpaceRadius: hole,
                    sectionsSpace: 2,
                    sections: [
                      for (final (i, row) in rows.indexed)
                        PieChartSectionData(
                          value: row.total * t,
                          color: row.category.color,
                          radius: i == selected ? thickness + 6 : thickness,
                          showTitle: false,
                        ),
                      // The sweep: an invisible slice holds the part of the
                      // circle the coloured ones haven't reached yet.
                      if (t < 1)
                        PieChartSectionData(
                          value: rowsTotal * (1 - t),
                          color: Colors.transparent,
                          radius: thickness,
                          showTitle: false,
                        ),
                    ],
                    pieTouchData: PieTouchData(
                      touchCallback: (event, response) {
                        if (!event.isInterestedForInteractions) return;
                        final index =
                            response?.touchedSection?.touchedSectionIndex ?? -1;
                        if (index < rows.length) {
                          onSelected(index < 0 ? null : index);
                        }
                      },
                    ),
                  ),
                ),
              ),
            ),
            // The middle: amount and what it is. Width-capped so a long
            // category name ellipsizes inside the hole.
            SizedBox(
              width: hole * 1.7,
              child: AnimatedSwitcher(
                duration: Motion.fast,
                child: Column(
                  key: ValueKey(selected),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AmountText(
                        selectedRow?.total ?? total,
                        style: context.text.titleMedium,
                      ),
                    ),
                    Text(
                      selectedRow?.category.displayName ?? Strings.homeSpent,
                      style: context.text.labelSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
