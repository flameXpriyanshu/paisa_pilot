import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../core/widgets/expense_tile.dart';
import '../../../data/expense.dart';
import '../../add/add_expense_flow.dart';
import '../transactions_cubit.dart';

/// Swipe left to delete (with Undo), tap to edit in Confirm.
///
/// The cubit hides the row at once and only calls the API after the Undo
/// window, so a mistaken swipe costs nothing.
class DismissibleExpenseTile extends StatelessWidget {
  const DismissibleExpenseTile({super.key, required this.expense});

  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TransactionsCubit>();
    return Dismissible(
      key: ValueKey(expense.id),
      direction: DismissDirection.endToStart,
      background: const _DeleteBackground(),
      onDismissed: (_) {
        cubit.delete(expense.id);
        showAppSnackBar(Strings.expenseDeleted, onUndo: cubit.undoDelete);
      },
      child: ExpenseTile(
        merchant: expense.merchant,
        amount: expense.amount,
        category: expense.category,
        subtitle:
            '${expense.category.displayName} · ${expense.paymentMode.displayName}',
        onTap: () => openEditExpenseFlow(context, expense),
      ),
    );
  }
}

/// The red strip revealed under the row while swiping.
class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: Gap.l),
      decoration: BoxDecoration(
        color: colors.error,
        borderRadius: BorderRadius.circular(Corners.card),
      ),
      child: Icon(Icons.delete_outline_rounded, color: colors.onError),
    );
  }
}
