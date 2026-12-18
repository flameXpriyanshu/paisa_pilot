import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/network/api_failure.dart';
import '../../../../core/network/server_warmup.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/strings.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../data/expense.dart';
import '../../data/expense_repository.dart';
import 'add_expense_cubit.dart';
import 'widgets/add_sheet.dart';

/// + button: Add sheet → Confirm → "Saved ₹450 to Food · Undo".
///
/// One [AddExpenseCubit] is shared by the sheet and Confirm, so the AI's
/// answer carries over. This function creates it and closes it at the end.
///
/// [sentence] (from the voice assistant: "200 rupees dal aur tel") goes
/// straight to the AI, as if typed and sent; Confirm then opens filled in,
/// with the usual checks and duplicate warning on Save.
Future<void> openAddExpenseFlow(
  BuildContext context, {
  String? sentence,
}) async {
  warmUpServer(); // the AI call is next: wake a sleeping server now
  final cubit = getIt<AddExpenseCubit>();
  final formReady = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: AddSheet(initialText: sentence),
    ),
  );

  if ((formReady ?? false) && context.mounted) {
    final saved = await context.push<Expense>(Routes.confirm, extra: cubit);
    if (saved != null) {
      _showSaved(
        saved,
        undo: () => getIt<ExpenseRepository>().delete(saved.id),
      );
    }
  }
  await cubit.close();
}

/// Tap on an expense: Confirm in edit mode. Undo puts the old values back.
Future<void> openEditExpenseFlow(BuildContext context, Expense expense) async {
  final cubit = getIt<AddExpenseCubit>()..startEdit(expense);
  final saved = await context.push<Expense>(Routes.confirm, extra: cubit);
  if (saved != null) {
    _showSaved(
      saved,
      undo: () => getIt<ExpenseRepository>().update(
        expense.id,
        ExpenseDraft.fromExpense(expense),
      ),
    );
  }
  await cubit.close();
}

void _showSaved(Expense saved, {required Future<Object?> Function() undo}) {
  showAppSnackBar(
    Strings.saved(formatRupees(saved.amount), saved.category.displayName),
    onUndo: () async {
      try {
        await undo();
      } catch (error) {
        // Offline says "offline", not a generic server error.
        showAppSnackBar(ApiFailure.from(error).message);
      }
    },
  );
}
