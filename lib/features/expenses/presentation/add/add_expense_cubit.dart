import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/expense_category.dart';
import '../../../../core/models/payment_mode.dart';
import '../../../../core/network/api_failure.dart';
import '../../../../core/strings.dart';
import '../../../../core/utils/dates.dart';
import '../../../../core/utils/money.dart';
import '../../data/expense.dart';
import '../../data/expense_repository.dart';
import '../../data/receipt_text_reader.dart';
import 'add_expense_state.dart';
import 'expense_form_validator.dart';

/// Drives the Add sheet and the Confirm screen. Every way of adding or
/// editing an expense ends in the same form, so this one cubit covers
/// typed text, receipt photos, manual entry and editing.
class AddExpenseCubit extends Cubit<AddExpenseState> {
  AddExpenseCubit(
    this._repository,
    this._receiptReader, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(AddExpenseState(spentAt: dateOnly((clock ?? DateTime.now)())));

  final ExpenseRepository _repository;
  final ReceiptTextReader _receiptReader;
  final DateTime Function() _clock;

  /// Fields the AI is less sure about than this get an amber outline.
  static const lowConfidenceThreshold = 0.7;

  /// ML Kit finding less text than this means a blurry or empty photo.
  static const minReceiptChars = 20;

  DateTime get _today => dateOnly(_clock());

  /// "Enter manually": an empty form. Most target users pay by UPI.
  void startManual() => emit(
    AddExpenseState(
      status: AddExpenseStatus.ready,
      spentAt: _today,
      paymentMode: PaymentMode.upi,
    ),
  );

  /// Opens an existing expense in the same form.
  void startEdit(Expense expense) => emit(
    AddExpenseState(
      status: AddExpenseStatus.ready,
      source: expense.source,
      editing: expense,
      amountText: rupeesToInputText(expense.amount),
      merchant: expense.merchant,
      spentAt: expense.spentAt,
      category: expense.category,
      paymentMode: expense.paymentMode,
      note: expense.note ?? '',
      aiConfidence: expense.aiConfidence,
    ),
  );

  /// "250 auto rickshaw" → AI → form.
  Future<void> extractFromText(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.status == AddExpenseStatus.extracting) return;
    emit(
      AddExpenseState(
        status: AddExpenseStatus.extracting,
        source: ExpenseSource.text,
        typedText: trimmed,
        spentAt: _today,
      ),
    );
    await _extract(trimmed, ExpenseSource.text);
  }

  /// Receipt photo → ML Kit text (on the phone) → AI → form.
  Future<void> extractFromImage(String imagePath) async {
    if (state.status == AddExpenseStatus.extracting) return;
    emit(
      AddExpenseState(
        status: AddExpenseStatus.extracting,
        source: ExpenseSource.receipt,
        receiptPath: imagePath,
        spentAt: _today,
      ),
    );

    String text;
    try {
      text = await _receiptReader.read(imagePath);
    } catch (_) {
      text = '';
    }
    if (isClosed) return;

    if (text.trim().length < minReceiptChars) {
      emit(
        state.copyWith(
          status: AddExpenseStatus.failure,
          message: Strings.readFailed,
        ),
      );
      return;
    }
    await _extract(text, ExpenseSource.receipt);
  }

  Future<void> _extract(String text, ExpenseSource source) async {
    ExtractionResult result;
    try {
      result = await _repository.extract(text, source);
    } catch (error) {
      final failure = ApiFailure.from(error);
      if (isClosed) return;
      if (failure.kind == ApiFailureKind.offline ||
          failure.kind == ApiFailureKind.sessionExpired) {
        emit(
          state.copyWith(
            status: AddExpenseStatus.failure,
            message: failure.message,
          ),
        );
        return;
      }
      // AI too slow (over 10 s) or broken: open Confirm with empty fields so
      // the user can type instead of waiting.
      result = ExtractionResult.empty;
    }
    if (isClosed) return;
    _applyExtraction(result);
  }

  void _applyExtraction(ExtractionResult result) {
    final low = <ExpenseField>{};
    final confidences = <double>[];

    void check(ExpenseField field, String key, Object? value) {
      if (!result.extracted || value == null) return;
      final confidence = result.confidence[key] ?? 0;
      confidences.add(confidence);
      if (confidence < lowConfidenceThreshold) low.add(field);
    }

    check(ExpenseField.amount, 'amount', result.amount);
    check(ExpenseField.merchant, 'merchant', result.merchant);
    check(ExpenseField.date, 'spent_at', result.spentAt);
    check(ExpenseField.category, 'category', result.category);
    check(ExpenseField.paymentMode, 'payment_mode', result.paymentMode);

    // "200 on dal and tel" → note "Dal and oil". Never overwrite a note
    // the user already typed: their words beat the AI's.
    final aiNote = result.note?.trim() ?? '';
    final useAiNote =
        result.extracted && aiNote.isNotEmpty && state.note.trim().isEmpty;

    final aiDate = result.spentAt;
    emit(
      state.copyWith(
        status: AddExpenseStatus.ready,
        amountText: result.amount == null
            ? ''
            : rupeesToInputText(result.amount!),
        merchant: result.merchant ?? '',
        spentAt: aiDate == null || aiDate.isAfter(_today) ? _today : aiDate,
        category: result.category,
        paymentMode: result.paymentMode,
        note: useAiNote ? aiNote : null,
        noteFromAi: useAiNote,
        lowConfidence: low,
        aiConfidence: confidences.isEmpty ? null : confidences.reduce(math.min),
        message: null,
      ),
    );
  }

  void updateAmount(String text) =>
      _update(ExpenseField.amount, state.copyWith(amountText: text));

  void updateMerchant(String text) =>
      _update(ExpenseField.merchant, state.copyWith(merchant: text));

  void updateDate(DateTime date) =>
      _update(ExpenseField.date, state.copyWith(spentAt: dateOnly(date)));

  void updateCategory(ExpenseCategory category) =>
      _update(ExpenseField.category, state.copyWith(category: category));

  void updatePaymentMode(PaymentMode mode) =>
      _update(ExpenseField.paymentMode, state.copyWith(paymentMode: mode));

  /// Typing in the note makes it the user's own, so "Filled by AI" goes.
  void updateNote(String text) =>
      _update(ExpenseField.note, state.copyWith(note: text, noteFromAi: false));

  /// Once the user touches a field they have checked it: drop its amber
  /// outline and its error (Save checks everything again).
  void _update(ExpenseField field, AddExpenseState next) {
    emit(
      next.copyWith(
        lowConfidence: {...next.lowConfidence}..remove(field),
        errors: {...next.errors}..remove(field),
      ),
    );
  }

  /// Validates, then creates or updates the expense.
  Future<void> save({bool allowDuplicate = false}) async {
    if (state.isBusy) return;

    final errors = validateExpenseForm(
      amountText: state.amountText,
      merchant: state.merchant,
      spentAt: state.spentAt,
      category: state.category,
      paymentMode: state.paymentMode,
      note: state.note,
      today: _today,
    );
    if (errors.isNotEmpty) {
      emit(state.copyWith(status: AddExpenseStatus.ready, errors: errors));
      return;
    }

    final note = state.note.trim();
    final draft = ExpenseDraft(
      amount: parseRupees(state.amountText)!,
      merchant: state.merchant.trim(),
      category: state.category!,
      paymentMode: state.paymentMode!,
      spentAt: state.spentAt,
      note: note.isEmpty ? null : note,
      source: state.source,
      aiConfidence: state.aiConfidence,
    );

    emit(
      state.copyWith(
        status: AddExpenseStatus.saving,
        errors: const {},
        message: null,
      ),
    );
    try {
      final editing = state.editing;
      final saved = editing != null
          ? await _repository.update(editing.id, draft)
          : await _repository.create(draft, allowDuplicate: allowDuplicate);
      if (isClosed) return;
      emit(state.copyWith(status: AddExpenseStatus.saved, savedExpense: saved));
    } catch (error) {
      if (isClosed) return;
      _onSaveFailed(ApiFailure.from(error));
    }
  }

  void _onSaveFailed(ApiFailure failure) {
    final field = expenseFieldFromApi(failure.field);
    if (failure.kind == ApiFailureKind.duplicate) {
      emit(state.copyWith(status: AddExpenseStatus.duplicate));
    } else if (failure.kind == ApiFailureKind.validation && field != null) {
      emit(
        state.copyWith(
          status: AddExpenseStatus.ready,
          errors: {field: failure.message},
        ),
      );
    } else {
      emit(
        state.copyWith(
          status: AddExpenseStatus.failure,
          message: failure.message,
        ),
      );
    }
  }

  /// The user chose not to add the duplicate.
  void dismissDuplicate() =>
      emit(state.copyWith(status: AddExpenseStatus.ready));

  /// Edit mode's Delete (after the user confirmed). Home and Transactions
  /// refresh themselves: the repository broadcasts every delete.
  Future<void> delete() async {
    final editing = state.editing;
    if (editing == null || state.isBusy) return;

    emit(
      state.copyWith(
        status: AddExpenseStatus.deleting,
        errors: const {},
        message: null,
      ),
    );
    try {
      await _repository.delete(editing.id);
      if (isClosed) return;
      emit(state.copyWith(status: AddExpenseStatus.deleted));
    } catch (error) {
      if (isClosed) return;
      // Shown above the Save button, like a failed save.
      emit(
        state.copyWith(
          status: AddExpenseStatus.failure,
          message: ApiFailure.from(error).message,
        ),
      );
    }
  }
}
