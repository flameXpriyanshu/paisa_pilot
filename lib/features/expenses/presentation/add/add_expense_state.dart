import 'package:equatable/equatable.dart';

import '../../../../core/models/expense_category.dart';
import '../../../../core/models/payment_mode.dart';
import '../../data/expense.dart';
import 'expense_form_validator.dart';

enum AddExpenseStatus {
  /// Add sheet is open, nothing sent yet.
  idle,

  /// "Filling in details…": ML Kit and/or the AI are working.
  extracting,

  /// The form is ready on the Confirm screen.
  ready,
  saving,
  saved,

  /// The server says this looks like a duplicate; ask the user.
  duplicate,

  /// Edit mode: the expense is being deleted, then it is gone.
  deleting,
  deleted,

  /// [AddExpenseState.message] says what went wrong.
  failure,
}

/// One state class for the whole form, updated with [copyWith].
///
/// A form changes one field at a time; with a single class each update
/// keeps every other field as it was. Separate state classes per step would
/// have to copy all the fields across on every transition.
class AddExpenseState extends Equatable {
  const AddExpenseState({
    required this.spentAt,
    this.status = AddExpenseStatus.idle,
    this.source = ExpenseSource.manual,
    this.editing,
    this.typedText,
    this.receiptPath,
    this.amountText = '',
    this.merchant = '',
    this.category,
    this.paymentMode,
    this.note = '',
    this.noteFromAi = false,
    this.lowConfidence = const {},
    this.aiConfidence,
    this.errors = const {},
    this.message,
    this.savedExpense,
  });

  final AddExpenseStatus status;
  final ExpenseSource source;

  /// The expense being edited, or null when adding a new one.
  final Expense? editing;

  /// The sentence the user typed (shown at the top of Confirm).
  final String? typedText;

  /// Path of the receipt photo (thumbnail at the top of Confirm).
  final String? receiptPath;

  // Form fields. Amount stays as typed text so "450." doesn't jump around.
  final String amountText;
  final String merchant;
  final DateTime spentAt;
  final ExpenseCategory? category;
  final PaymentMode? paymentMode;
  final String note;

  /// True while [note] is exactly what the AI wrote ("Dal and oil"), so
  /// Confirm can mark it "Filled by AI". Typing in the note clears it.
  final bool noteFromAi;

  /// Fields the AI was unsure about (confidence under 0.7): amber outline.
  final Set<ExpenseField> lowConfidence;

  /// Lowest per-field AI confidence, saved with the expense.
  final double? aiConfidence;

  /// Validation messages per field, shown after Save is tapped.
  final Map<ExpenseField, String> errors;

  final String? message;

  /// Set when [status] is [AddExpenseStatus.saved].
  final Expense? savedExpense;

  bool get isEditing => editing != null;

  /// The AI read a sentence or receipt but found no shop ("200 on dal and
  /// tel"), so Confirm gently asks where it was bought. The AI never
  /// invents a merchant; the user names it.
  bool get askForMerchant =>
      !isEditing && source != ExpenseSource.manual && merchant.trim().isEmpty;

  /// Saving or deleting: every button waits.
  bool get isBusy =>
      status == AddExpenseStatus.saving || status == AddExpenseStatus.deleting;

  AddExpenseState copyWith({
    AddExpenseStatus? status,
    String? amountText,
    String? merchant,
    DateTime? spentAt,
    Object? category = _keep,
    Object? paymentMode = _keep,
    String? note,
    bool? noteFromAi,
    Set<ExpenseField>? lowConfidence,
    Object? aiConfidence = _keep,
    Map<ExpenseField, String>? errors,
    Object? message = _keep,
    Object? savedExpense = _keep,
  }) {
    // `_keep` tells "not passed" apart from "set to null" for nullable
    // fields, so `copyWith(message: null)` clears the message.
    return AddExpenseState(
      status: status ?? this.status,
      source: source,
      editing: editing,
      typedText: typedText,
      receiptPath: receiptPath,
      amountText: amountText ?? this.amountText,
      merchant: merchant ?? this.merchant,
      spentAt: spentAt ?? this.spentAt,
      category: identical(category, _keep)
          ? this.category
          : category as ExpenseCategory?,
      paymentMode: identical(paymentMode, _keep)
          ? this.paymentMode
          : paymentMode as PaymentMode?,
      note: note ?? this.note,
      noteFromAi: noteFromAi ?? this.noteFromAi,
      lowConfidence: lowConfidence ?? this.lowConfidence,
      aiConfidence: identical(aiConfidence, _keep)
          ? this.aiConfidence
          : aiConfidence as double?,
      errors: errors ?? this.errors,
      message: identical(message, _keep) ? this.message : message as String?,
      savedExpense: identical(savedExpense, _keep)
          ? this.savedExpense
          : savedExpense as Expense?,
    );
  }

  @override
  List<Object?> get props => [
    status,
    source,
    editing,
    typedText,
    receiptPath,
    amountText,
    merchant,
    spentAt,
    category,
    paymentMode,
    note,
    noteFromAi,
    lowConfidence,
    aiConfidence,
    errors,
    message,
    savedExpense,
  ];
}

const Object _keep = Object();
