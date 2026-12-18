import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/app_card.dart';

/// One small fact about the month: an icon, a big value, a label and a
/// short caption ("₹413 · Daily average · over 18 days").
///
/// Every line has a fixed height, so three tiles side by side always line
/// up even when one value is scaled down to fit.
class InsightTile extends StatelessWidget {
  const InsightTile({
    super.key,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    required this.caption,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return MergeSemantics(
      child: AppCard(
        padding: const EdgeInsets.all(Gap.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(Corners.input - 2),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(height: Gap.sm),
            // A fixed-height box: a long amount shrinks instead of wrapping.
            SizedBox(
              height: 24,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: text.titleMedium?.copyWith(
                    fontSize: 18,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: text.labelMedium?.copyWith(
                color: context.colors.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              caption,
              style: text.labelSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
