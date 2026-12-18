import 'package:flutter/material.dart';

import '../../../../../core/models/expense_category.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/category_chip.dart';

/// All eight categories as chips that wrap onto several lines, so every
/// option is visible without scrolling.
class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final ExpenseCategory? selected;
  final ValueChanged<ExpenseCategory> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Gap.s,
      runSpacing: Gap.s,
      children: [
        for (final category in ExpenseCategory.values)
          CategoryChip(
            category: category,
            selected: selected == category,
            onSelected: (_) => onChanged(category),
          ),
      ],
    );
  }
}
