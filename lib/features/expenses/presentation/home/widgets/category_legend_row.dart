import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/amount_text.dart';
import '../../../../../core/widgets/category_badge.dart';
import '../../../data/expense.dart';

/// One legend row under the donut: badge (the category's colour and icon),
/// name, amount and share of the month. Tapping it selects the matching
/// slice; the selected row gets a soft tint in the category's colour.
class CategoryLegendRow extends StatelessWidget {
  const CategoryLegendRow({
    super.key,
    required this.row,
    required this.percent,
    required this.selected,
    required this.onTap,
  });

  final CategoryTotal row;
  final int percent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final color = row.category.color;
    final radius = BorderRadius.circular(Corners.input);

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? color.withValues(alpha: 0.10) : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Gap.s,
              vertical: Gap.xs + 2,
            ),
            child: Row(
              children: [
                CategoryBadge(category: row.category, size: 32),
                const SizedBox(width: Gap.sm),
                Expanded(
                  child: Text(
                    row.category.displayName,
                    style: text.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: Gap.s),
                AmountText(row.total, style: text.titleSmall),
                // Fixed width so the percentages form a tidy column.
                SizedBox(
                  width: 44,
                  child: Text(
                    '$percent%',
                    textAlign: TextAlign.end,
                    style: text.labelMedium?.copyWith(
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
