import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/money.dart';

/// "↓ ₹2,300 less than last month" in green, or "↑ … more …" in red.
///
/// Drawn on a card-coloured pill so the green and red keep their contrast
/// on top of the teal hero gradient.
class ChangePill extends StatelessWidget {
  const ChangePill({super.key, required this.change});

  /// This month minus last month, in rupees. Negative = spent less.
  final double change;

  @override
  Widget build(BuildContext context) {
    final spentLess = change < 0;
    final color = spentLess ? AppColors.success : AppColors.error;
    final label = spentLess
        ? Strings.lessThanLastMonth(formatRupees(-change))
        : Strings.moreThanLastMonth(formatRupees(change));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.sm, vertical: 6),
      decoration: BoxDecoration(
        color: context.theme.cardTheme.color ?? context.colors.surface,
        borderRadius: BorderRadius.circular(Corners.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            spentLess ? Icons.trending_down_rounded : Icons.trending_up_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(width: Gap.xs),
          Flexible(
            child: Text(
              label,
              style: context.text.labelLarge?.copyWith(
                color: color,
                fontFeatures: AppTypography.tabularFigures,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
