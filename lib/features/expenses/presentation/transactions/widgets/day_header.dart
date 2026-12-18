import 'package:flutter/material.dart';

import '../../../../../core/responsive/responsive.dart';
import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/dates.dart';
import '../../../../../core/widgets/amount_text.dart';
import '../transactions_state.dart';

/// "Today", "Yesterday" or a date, with that day's total in a pill.
///
/// Painted on the page colour (not transparent) because it is pinned: rows
/// scroll underneath it and must not show through.
class DayHeader extends StatelessWidget {
  const DayHeader({super.key, required this.group});

  final DayGroup group;

  String _label() {
    final today = dateOnly(DateTime.now());
    if (group.day == today) return Strings.today;
    if (group.day == today.subtract(const Duration(days: 1))) {
      return Strings.yesterday;
    }
    return formatDayHeader(group.day);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ColoredBox(
      color: colors.surface,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          context.pagePadding,
          Gap.m,
          context.pagePadding,
          Gap.s,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _label(),
                style: context.text.titleSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(Corners.pill),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Gap.sm,
                  vertical: Gap.xs,
                ),
                child: AmountText(
                  group.total,
                  style: context.text.labelLarge,
                  color: colors.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
