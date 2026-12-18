import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';

/// A circular progress ring with the percentage used in the middle.
///
/// The colour tells the story before the numbers do: brand colour while
/// there is room, amber from 75 % and red once the budget is exceeded.
class BudgetRing extends StatelessWidget {
  const BudgetRing({super.key, required this.used, this.size = 56});

  /// Share of the budget spent: 0.5 = half, 1.2 = 20 % over.
  final double used;
  final double size;

  /// Picks the ring colour for a share of the budget spent.
  static Color colorFor(BuildContext context, double used) => used > 1
      ? AppColors.error
      : used >= 0.75
      ? AppColors.warning
      : context.colors.primary;

  @override
  Widget build(BuildContext context) {
    final color = colorFor(context, used);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Grows from empty, like the bars on the rest of the page.
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: used.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 800),
            curve: Motion.curve,
            builder: (context, value, _) => SizedBox.square(
              dimension: size,
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: 6,
                strokeCap: StrokeCap.round,
                color: color,
                backgroundColor: color.withValues(alpha: 0.16),
              ),
            ),
          ),
          // FittedBox: "100%+" still fits inside a small ring.
          Padding(
            padding: const EdgeInsets.all(10),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${(used * 100).round()}%',
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.onSurface,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
