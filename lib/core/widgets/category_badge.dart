import 'package:flutter/material.dart';

import '../models/expense_category.dart';
import '../theme/app_theme.dart';

/// A category's icon on a soft tint of its own colour, in a rounded square.
///
/// Used on expense rows and the Home category bars, so a category is
/// recognisable by colour before the user reads its name.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.category, this.size = 44});

  final ExpenseCategory category;

  /// Width and height of the badge; the icon scales with it.
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = category.color;
    // A stronger tint in dark mode, where a faint one would disappear.
    final tint = context.theme.brightness == Brightness.light ? 0.14 : 0.24;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: tint),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(category.icon, size: size * 0.5, color: color),
    );
  }
}
