import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';

/// Amber "Check this" pill next to a field the AI was unsure about.
///
/// [onDark] gives a solid amber pill with white text, for use on the
/// coloured amount card where a light tint would not be readable.
class CheckThisBadge extends StatelessWidget {
  const CheckThisBadge({super.key, this.onDark = false});

  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final foreground = onDark ? Colors.white : AppColors.warning;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: onDark
            ? AppColors.warning
            : AppColors.warning.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(Corners.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.s, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.info_outline_rounded, size: 14, color: foreground),
            const SizedBox(width: Gap.xs),
            Text(
              Strings.checkThis,
              style: context.text.labelMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
