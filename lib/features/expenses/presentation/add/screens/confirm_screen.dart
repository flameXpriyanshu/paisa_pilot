import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/responsive/responsive.dart';
import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/dates.dart';
import '../../../../../core/widgets/app_snack_bar.dart';
import '../add_expense_cubit.dart';
import '../add_expense_state.dart';
import '../expense_form_validator.dart';
import '../widgets/amount_hero_field.dart';
import '../widgets/category_picker.dart';
import '../widgets/date_field.dart';
import '../widgets/form_section.dart';
import '../widgets/payment_mode_selector.dart';
import '../widgets/save_bar.dart';
import '../widgets/source_preview.dart';

/// Check the AI's guesses, fix anything, save. Also used to edit an
/// existing expense, which can be deleted from here too. Pops with the
/// saved Expense, or null on Discard or Delete.
class ConfirmScreen extends StatefulWidget {
  const ConfirmScreen({super.key});

  /// A form reads best in a narrow column, even on a tablet.
  static const maxWidth = 560.0;

  @override
  State<ConfirmScreen> createState() => _ConfirmScreenState();
}

class _ConfirmScreenState extends State<ConfirmScreen> {
  // Text fields keep their own controllers, filled once from the state.
  // After that only the user changes them, so they never fight the cubit.
  late final TextEditingController _amount;
  late final TextEditingController _merchant;
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    final state = context.read<AddExpenseCubit>().state;
    _amount = TextEditingController(text: state.amountText);
    _merchant = TextEditingController(text: state.merchant);
    _note = TextEditingController(text: state.note);
  }

  @override
  void dispose() {
    _amount.dispose();
    _merchant.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate(DateTime current) async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isAfter(today) ? today : current,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (picked != null && mounted) {
      context.read<AddExpenseCubit>().updateDate(picked);
    }
  }

  Future<void> _askAboutDuplicate() async {
    final cubit = context.read<AddExpenseCubit>();
    final addAgain = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.content_copy_rounded),
        content: Text(Strings.duplicateQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(Strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(Strings.addAgain),
          ),
        ],
      ),
    );
    if (addAgain ?? false) {
      await cubit.save(allowDuplicate: true);
    } else {
      cubit.dismissDuplicate();
    }
  }

  /// Deleting can't be undone from here, so ask first.
  Future<void> _confirmDelete() async {
    final cubit = context.read<AddExpenseCubit>();
    final colors = context.colors;
    final delete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(Icons.delete_outline_rounded, color: colors.error),
        title: Text(Strings.confirmDeleteQuestion),
        content: Text(Strings.confirmDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(Strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(64, 48),
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(Strings.confirmDelete),
          ),
        ],
      ),
    );
    if (delete ?? false) await cubit.delete();
  }

  void _onStatusChanged(BuildContext context, AddExpenseState state) {
    switch (state.status) {
      case AddExpenseStatus.saved:
        context.pop(state.savedExpense);
      case AddExpenseStatus.deleted:
        // Pop with null so the edit flow shows no "Saved" snackbar; the
        // root messenger keeps this one visible after Confirm closes.
        context.pop();
        showAppSnackBar(
          Strings.expenseDeleted,
          icon: Icons.delete_outline_rounded,
        );
      case AddExpenseStatus.duplicate:
        _askAboutDuplicate();
      // Failures are shown inline by SaveBar, so nothing to do here.
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AddExpenseCubit>();
    return BlocConsumer<AddExpenseCubit, AddExpenseState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStatusChanged,
      builder: (context, state) {
        final saving = state.status == AddExpenseStatus.saving;
        final busy = state.isBusy;
        bool low(ExpenseField field) => state.lowConfidence.contains(field);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              state.isEditing ? Strings.editTitle : Strings.confirmTitle,
            ),
            actions: [
              if (state.isEditing)
                _DeleteAction(
                  deleting: state.status == AddExpenseStatus.deleting,
                  onPressed: busy ? null : _confirmDelete,
                ),
              TextButton(
                onPressed: busy ? null : () => context.pop(),
                child: Text(Strings.discard),
              ),
              const SizedBox(width: Gap.s),
            ],
          ),
          bottomNavigationBar: SaveBar(
            saving: saving,
            enabled: !busy,
            onSave: cubit.save,
            maxWidth: ConfirmScreen.maxWidth,
            error: state.status == AddExpenseStatus.failure
                ? state.message ?? Strings.serverError
                : null,
          ),
          body: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              context.pagePadding,
              Gap.s,
              context.pagePadding,
              Gap.l,
            ),
            child: ResponsiveCenter(
              maxWidth: ConfirmScreen.maxWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!state.isEditing) ...[
                    SourcePreview(state: state),
                    const SizedBox(height: Gap.m),
                  ],
                  AmountHeroField(
                    controller: _amount,
                    onChanged: cubit.updateAmount,
                    autofocus: !state.isEditing && state.amountText.isEmpty,
                    low: low(ExpenseField.amount),
                    error: state.errors[ExpenseField.amount],
                  ),
                  const SizedBox(height: Gap.l),
                  FormSection(
                    label: Strings.merchant,
                    low: low(ExpenseField.merchant),
                    child: TextField(
                      controller: _merchant,
                      maxLength: 60,
                      textCapitalization: TextCapitalization.words,
                      onChanged: cubit.updateMerchant,
                      decoration: confirmFieldDecoration(
                        low: low(ExpenseField.merchant),
                        error: state.errors[ExpenseField.merchant],
                        // The AI found what was bought but no shop.
                        helper: state.askForMerchant
                            ? Strings.confirmMerchantAsk
                            : null,
                        prefixIcon: const Icon(Icons.storefront_outlined),
                      ).copyWith(counterText: ''),
                    ),
                  ),
                  const SizedBox(height: Gap.m),
                  FormSection(
                    label: Strings.date,
                    low: low(ExpenseField.date),
                    child: DateField(
                      date: state.spentAt,
                      onTap: () => _pickDate(state.spentAt),
                      low: low(ExpenseField.date),
                      error: state.errors[ExpenseField.date],
                    ),
                  ),
                  const SizedBox(height: Gap.l),
                  FormSection(
                    label: Strings.category,
                    low: low(ExpenseField.category),
                    error: state.errors[ExpenseField.category],
                    outlineWhenLow: true,
                    child: CategoryPicker(
                      selected: state.category,
                      onChanged: cubit.updateCategory,
                    ),
                  ),
                  const SizedBox(height: Gap.l),
                  FormSection(
                    label: Strings.paymentMode,
                    low: low(ExpenseField.paymentMode),
                    error: state.errors[ExpenseField.paymentMode],
                    outlineWhenLow: true,
                    child: PaymentModeSelector(
                      selected: state.paymentMode,
                      onChanged: cubit.updatePaymentMode,
                    ),
                  ),
                  const SizedBox(height: Gap.l),
                  FormSection(
                    label:
                        '${Strings.note} (${Strings.optional.toLowerCase()})',
                    aiFilled: state.noteFromAi,
                    child: TextField(
                      controller: _note,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: 200,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: cubit.updateNote,
                      decoration: confirmFieldDecoration(
                        low: false,
                        error: state.errors[ExpenseField.note],
                        hint: Strings.confirmNoteHint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Edit mode's red bin in the app bar. Shows a small spinner while the
/// delete is in flight, so a slow network doesn't look like a dead tap.
class _DeleteAction extends StatelessWidget {
  const _DeleteAction({required this.deleting, required this.onPressed});

  final bool deleting;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final error = context.colors.error;
    return IconButton(
      tooltip: Strings.confirmDeleteTooltip,
      color: error,
      onPressed: onPressed,
      icon: deleting
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: error),
            )
          : const Icon(Icons.delete_outline_rounded),
    );
  }
}
