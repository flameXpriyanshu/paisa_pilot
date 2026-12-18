import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/models/expense_category.dart';
import '../../../../../core/responsive/responsive.dart';
import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/category_chip.dart';
import '../transactions_cubit.dart';

/// One row of chips: "All" plus one per category. Scrolls sideways so all
/// eight categories fit on a phone without wrapping onto extra lines.
class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TransactionsCubit>();
    // select() rebuilds this row only when the chosen category changes,
    // not on every new page of results.
    final selected = context.select((TransactionsCubit c) => c.state.category);
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: context.pagePadding),
        itemCount: ExpenseCategory.values.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: Gap.s),
        itemBuilder: (context, index) {
          if (index == 0) {
            return ChoiceChip(
              avatar: const Icon(Icons.apps_rounded, size: 18),
              label: Text(Strings.allCategories),
              selected: selected == null,
              onSelected: (_) => cubit.filterCategory(null),
            );
          }
          final category = ExpenseCategory.values[index - 1];
          return CategoryChip(
            category: category,
            selected: selected == category,
            onSelected: (isSelected) =>
                cubit.filterCategory(isSelected ? category : null),
          );
        },
      ),
    );
  }
}
