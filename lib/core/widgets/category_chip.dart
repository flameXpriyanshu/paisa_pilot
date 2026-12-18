import 'package:flutter/material.dart';

import '../models/expense_category.dart';
import '../theme/app_theme.dart';

/// A selectable chip for one category, used on Confirm and as a filter on
/// Transactions. The icon always shows in the category's colour; when
/// selected, the chip fills with a tint of that colour.
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.category,
    required this.selected,
    required this.onSelected,
  });

  final ExpenseCategory category;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final color = category.color;
    return ChoiceChip(
      avatar: Icon(category.icon, size: 18, color: color),
      label: Text(category.displayName),
      selected: selected,
      onSelected: onSelected,
      selectedColor: color.withValues(alpha: 0.18),
      side: BorderSide(
        color: selected ? color : context.colors.outlineVariant,
        width: selected ? 1.4 : 1,
      ),
    );
  }
}
