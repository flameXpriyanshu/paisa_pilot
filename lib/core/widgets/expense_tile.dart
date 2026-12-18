import 'package:flutter/material.dart';

import '../models/expense_category.dart';
import '../theme/app_theme.dart';
import 'amount_text.dart';
import 'category_badge.dart';

/// One expense row: category badge, merchant, a subtitle and the amount.
///
/// Takes plain values instead of an `Expense` so `core/` never depends on a
/// feature folder.
class ExpenseTile extends StatelessWidget {
  const ExpenseTile({
    super.key,
    required this.merchant,
    required this.amount,
    required this.category,
    this.subtitle,
    this.onTap,
    this.dense = false,
    this.padding = const EdgeInsets.symmetric(vertical: Gap.s),
  });

  final String merchant;
  final double amount;
  final ExpenseCategory category;

  /// Defaults to the category name, e.g. "Food".
  final String? subtitle;
  final VoidCallback? onTap;

  /// A smaller badge and tighter spacing, for long lists.
  final bool dense;

  /// Space around the row. No side padding by default so the row lines up
  /// with the page margin; pass some when the row sits inside a card.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Corners.input),
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            CategoryBadge(category: category, size: dense ? 36 : 44),
            SizedBox(width: dense ? Gap.sm : Gap.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    merchant,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle ?? category.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: Gap.sm),
            AmountText(amount, style: text.titleMedium),
          ],
        ),
      ),
    );
  }
}
