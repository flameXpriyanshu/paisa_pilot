import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/core/models/payment_mode.dart';
import 'package:paisa_pilot/core/network/api_failure.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/expenses/data/expense.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/add_expense_cubit.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/add_expense_state.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/expense_form_validator.dart';

import '../../../../helpers/fixtures.dart';

void main() {
  late MockExpenseRepository repository;
  late MockReceiptTextReader reader;

  AddExpenseCubit buildCubit() =>
      AddExpenseCubit(repository, reader, clock: fixedClock);

  // "250 auto rickshaw": sure about amount and category, unsure about the
  // merchant name and payment mode.
  final autoRide = ExtractionResult(
    extracted: true,
    amount: 250,
    merchant: 'Auto rickshaw',
    spentAt: today,
    category: ExpenseCategory.transport,
    paymentMode: PaymentMode.cash,
    confidence: const {
      'amount': 0.95,
      'merchant': 0.5,
      'spent_at': 0.9,
      'category': 0.9,
      'payment_mode': 0.4,
    },
  );

  setUp(() {
    registerFallbacks();
    repository = MockExpenseRepository();
    reader = MockReceiptTextReader();
  });

  group('extract', () {
    blocTest<AddExpenseCubit, AddExpenseState>(
      'success fills the form and flags unsure fields in amber',
      setUp: () => when(
        () => repository.extract('250 auto rickshaw', ExpenseSource.text),
      ).thenAnswer((_) async => autoRide),
      build: buildCubit,
      act: (cubit) => cubit.extractFromText('  250 auto rickshaw '),
      expect: () => [
        isA<AddExpenseState>()
            .having((s) => s.status, 'status', AddExpenseStatus.extracting)
            .having((s) => s.typedText, 'typedText', '250 auto rickshaw'),
        isA<AddExpenseState>()
            .having((s) => s.status, 'status', AddExpenseStatus.ready)
            .having((s) => s.amountText, 'amountText', '250')
            .having((s) => s.merchant, 'merchant', 'Auto rickshaw')
            .having((s) => s.category, 'category', ExpenseCategory.transport)
            .having((s) => s.lowConfidence, 'lowConfidence', {
              ExpenseField.merchant,
              ExpenseField.paymentMode,
            })
            .having((s) => s.aiConfidence, 'aiConfidence', 0.4),
      ],
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'a slow or failed AI opens Confirm with empty fields',
      setUp: () => when(
        () => repository.extract(any(), any()),
      ).thenThrow(const ApiFailure(ApiFailureKind.timeout)),
      build: buildCubit,
      act: (cubit) => cubit.extractFromText('250 auto'),
      skip: 1,
      expect: () => [
        isA<AddExpenseState>()
            .having((s) => s.status, 'status', AddExpenseStatus.ready)
            .having((s) => s.amountText, 'amountText', '')
            .having((s) => s.lowConfidence, 'lowConfidence', isEmpty)
            .having((s) => s.spentAt, 'spentAt', today),
      ],
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'offline stays on the sheet with the offline message',
      setUp: () => when(
        () => repository.extract(any(), any()),
      ).thenThrow(const ApiFailure(ApiFailureKind.offline)),
      build: buildCubit,
      act: (cubit) => cubit.extractFromText('250 auto'),
      skip: 1,
      expect: () => [
        isA<AddExpenseState>()
            .having((s) => s.status, 'status', AddExpenseStatus.failure)
            .having((s) => s.message, 'message', Strings.offline),
      ],
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'a blurry receipt (under 20 characters) never reaches the AI',
      setUp: () => when(
        () => reader.read('blurry.jpg'),
      ).thenAnswer((_) async => 'T0TAL'),
      build: buildCubit,
      act: (cubit) => cubit.extractFromImage('blurry.jpg'),
      skip: 1,
      expect: () => [
        isA<AddExpenseState>()
            .having((s) => s.status, 'status', AddExpenseStatus.failure)
            .having((s) => s.message, 'message', Strings.readFailed),
      ],
      verify: (_) => verifyNever(() => repository.extract(any(), any())),
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'receipt text goes to the AI as a receipt',
      setUp: () {
        when(
          () => reader.read('bill.jpg'),
        ).thenAnswer((_) async => 'DMART\nTotal Rs 1120.00\nPaid by card');
        when(
          () => repository.extract(any(), ExpenseSource.receipt),
        ).thenAnswer((_) async => autoRide);
      },
      build: buildCubit,
      act: (cubit) => cubit.extractFromImage('bill.jpg'),
      verify: (cubit) {
        expect(cubit.state.status, AddExpenseStatus.ready);
        expect(cubit.state.receiptPath, 'bill.jpg');
      },
    );
  });

  group('validation', () {
    blocTest<AddExpenseCubit, AddExpenseState>(
      'Save on an empty manual form shows the doc messages',
      build: buildCubit,
      act: (cubit) => cubit
        ..startManual()
        ..save(),
      skip: 1,
      expect: () => [
        isA<AddExpenseState>().having((s) => s.errors, 'errors', {
          ExpenseField.amount: Strings.amountInvalid,
          ExpenseField.merchant: Strings.merchantInvalid,
          ExpenseField.category: Strings.categoryInvalid,
        }),
      ],
      verify: (_) => verifyNever(() => repository.create(any())),
    );

    test('rejects future dates, huge amounts and long notes', () {
      final errors = validateExpenseForm(
        amountText: '1000001',
        merchant: 'Croma',
        spentAt: today.add(const Duration(days: 1)),
        category: ExpenseCategory.shopping,
        paymentMode: PaymentMode.card,
        note: 'x' * 201,
        today: today,
      );
      expect(errors, {
        ExpenseField.amount: Strings.amountInvalid,
        ExpenseField.date: Strings.dateInvalid,
        ExpenseField.note: Strings.noteTooLong,
      });
    });

    blocTest<AddExpenseCubit, AddExpenseState>(
      'editing a field clears its amber outline',
      setUp: () => when(
        () => repository.extract(any(), any()),
      ).thenAnswer((_) async => autoRide),
      build: buildCubit,
      act: (cubit) async {
        await cubit.extractFromText('250 auto');
        cubit.updateMerchant('Ola Auto');
      },
      verify: (cubit) {
        expect(cubit.state.merchant, 'Ola Auto');
        expect(cubit.state.lowConfidence, {ExpenseField.paymentMode});
      },
    );
  });

  group('save', () {
    final saved = sampleExpense(id: 'new', amount: 250, merchant: 'Auto');

    void fillForm(AddExpenseCubit cubit) => cubit
      ..startManual()
      ..updateAmount('250')
      ..updateMerchant(' Auto ')
      ..updateCategory(ExpenseCategory.transport);

    blocTest<AddExpenseCubit, AddExpenseState>(
      'creates the expense in rupees with a trimmed merchant',
      setUp: () => when(
        () => repository.create(any(), allowDuplicate: false),
      ).thenAnswer((_) async => saved),
      build: buildCubit,
      act: (cubit) async {
        fillForm(cubit);
        await cubit.save();
      },
      skip: 4,
      expect: () => [
        isA<AddExpenseState>().having(
          (s) => s.status,
          'status',
          AddExpenseStatus.saving,
        ),
        isA<AddExpenseState>()
            .having((s) => s.status, 'status', AddExpenseStatus.saved)
            .having((s) => s.savedExpense, 'savedExpense', saved),
      ],
      verify: (_) {
        final draft =
            verify(
                  () => repository.create(captureAny(), allowDuplicate: false),
                ).captured.single
                as ExpenseDraft;
        expect(draft.amount, 250.0);
        expect(draft.merchant, 'Auto');
        expect(draft.paymentMode, PaymentMode.upi);
        expect(draft.spentAt, today);
      },
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'a duplicate asks first, then "Add again" forces it',
      setUp: () {
        when(
          () => repository.create(any(), allowDuplicate: false),
        ).thenThrow(const ApiFailure(ApiFailureKind.duplicate));
        when(
          () => repository.create(any(), allowDuplicate: true),
        ).thenAnswer((_) async => saved);
      },
      build: buildCubit,
      act: (cubit) async {
        fillForm(cubit);
        await cubit.save();
        expect(cubit.state.status, AddExpenseStatus.duplicate);
        await cubit.save(allowDuplicate: true);
      },
      verify: (cubit) => expect(cubit.state.status, AddExpenseStatus.saved),
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'editing calls update with the expense id',
      setUp: () => when(
        () => repository.update('e1', any()),
      ).thenAnswer((_) async => sampleExpense(amount: 500)),
      build: buildCubit,
      act: (cubit) async {
        cubit
          ..startEdit(sampleExpense())
          ..updateAmount('500');
        await cubit.save();
      },
      verify: (cubit) {
        expect(cubit.state.status, AddExpenseStatus.saved);
        verify(() => repository.update('e1', any())).called(1);
        verifyNever(() => repository.create(any()));
      },
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'an amount with decimals round-trips from edit to save',
      setUp: () => when(
        () => repository.update('e1', any()),
      ).thenAnswer((_) async => sampleExpense(amount: 450.5)),
      build: buildCubit,
      act: (cubit) async {
        cubit.startEdit(sampleExpense(amount: 450.5));
        expect(cubit.state.amountText, '450.50');
        await cubit.save();
      },
      verify: (_) {
        final draft =
            verify(() => repository.update('e1', captureAny())).captured.single
                as ExpenseDraft;
        expect(draft.amount, 450.5);
      },
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'a server amount error lands on the amount field',
      setUp: () => when(() => repository.create(any())).thenThrow(
        ApiFailure(
          ApiFailureKind.validation,
          serverMessage: Strings.amountInvalid,
          field: 'amount',
        ),
      ),
      build: buildCubit,
      act: (cubit) async {
        fillForm(cubit);
        await cubit.save();
      },
      verify: (cubit) => expect(cubit.state.errors, {
        ExpenseField.amount: Strings.amountInvalid,
      }),
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'a server validation error lands on its field',
      setUp: () => when(() => repository.create(any())).thenThrow(
        ApiFailure(
          ApiFailureKind.validation,
          serverMessage: Strings.dateInvalid,
          field: 'spent_at',
        ),
      ),
      build: buildCubit,
      act: (cubit) async {
        fillForm(cubit);
        await cubit.save();
      },
      verify: (cubit) {
        expect(cubit.state.status, AddExpenseStatus.ready);
        expect(cubit.state.errors, {ExpenseField.date: Strings.dateInvalid});
      },
    );
  });

  group('AI note', () {
    // "200 rupees on dal and tel": the AI writes what was bought into the
    // note, works out Groceries, and names no shop.
    final dalAndOil = ExtractionResult(
      extracted: true,
      amount: 200,
      spentAt: today,
      category: ExpenseCategory.groceries,
      note: 'Dal and oil',
      confidence: const {'amount': 0.95, 'spent_at': 0.9, 'category': 0.9},
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'prefills the note, marks it as AI and asks for the shop',
      setUp: () => when(
        () => repository.extract(any(), any()),
      ).thenAnswer((_) async => dalAndOil),
      build: buildCubit,
      act: (cubit) => cubit.extractFromText('200 rupees on dal and tel'),
      verify: (cubit) {
        expect(cubit.state.note, 'Dal and oil');
        expect(cubit.state.noteFromAi, isTrue);
        expect(cubit.state.category, ExpenseCategory.groceries);
        expect(cubit.state.merchant, '');
        expect(cubit.state.askForMerchant, isTrue);
      },
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'never overwrites a note the user typed while the AI was working',
      setUp: () => when(
        () => repository.extract(any(), any()),
      ).thenAnswer((_) async => dalAndOil),
      build: buildCubit,
      act: (cubit) async {
        final pending = cubit.extractFromText('200 rupees on dal and tel');
        // Status is "extracting" here; the AI answers after this note.
        cubit.updateNote('For mom');
        await pending;
      },
      verify: (cubit) {
        expect(cubit.state.status, AddExpenseStatus.ready);
        expect(cubit.state.note, 'For mom');
        expect(cubit.state.noteFromAi, isFalse);
        // The rest of the form is still filled in.
        expect(cubit.state.amountText, '200');
      },
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'typing in the note drops the "Filled by AI" mark',
      setUp: () => when(
        () => repository.extract(any(), any()),
      ).thenAnswer((_) async => dalAndOil),
      build: buildCubit,
      act: (cubit) async {
        await cubit.extractFromText('200 rupees on dal and tel');
        cubit.updateNote('Dal and mustard oil');
      },
      verify: (cubit) {
        expect(cubit.state.note, 'Dal and mustard oil');
        expect(cubit.state.noteFromAi, isFalse);
      },
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'a merchant from the AI means no "where did you buy it" helper',
      setUp: () => when(
        () => repository.extract(any(), any()),
      ).thenAnswer((_) async => autoRide),
      build: buildCubit,
      act: (cubit) => cubit.extractFromText('250 auto rickshaw'),
      verify: (cubit) {
        expect(cubit.state.askForMerchant, isFalse);
        expect(cubit.state.note, '');
        expect(cubit.state.noteFromAi, isFalse);
      },
    );
  });

  group('delete', () {
    blocTest<AddExpenseCubit, AddExpenseState>(
      'edit mode deletes through the repository, then closes',
      setUp: () => when(() => repository.delete('e1')).thenAnswer((_) async {}),
      build: buildCubit,
      act: (cubit) async {
        cubit.startEdit(sampleExpense());
        await cubit.delete();
      },
      skip: 1,
      expect: () => [
        isA<AddExpenseState>().having(
          (s) => s.status,
          'status',
          AddExpenseStatus.deleting,
        ),
        isA<AddExpenseState>().having(
          (s) => s.status,
          'status',
          AddExpenseStatus.deleted,
        ),
      ],
      verify: (_) => verify(() => repository.delete('e1')).called(1),
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'a failed delete keeps the screen open with the message',
      setUp: () => when(
        () => repository.delete(any()),
      ).thenThrow(const ApiFailure(ApiFailureKind.offline)),
      build: buildCubit,
      act: (cubit) async {
        cubit.startEdit(sampleExpense());
        await cubit.delete();
      },
      verify: (cubit) {
        expect(cubit.state.status, AddExpenseStatus.failure);
        expect(cubit.state.message, Strings.offline);
        expect(cubit.state.isEditing, isTrue);
      },
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'a new expense has nothing to delete',
      build: buildCubit,
      act: (cubit) async {
        cubit.startManual();
        await cubit.delete();
      },
      skip: 1,
      expect: () => const <AddExpenseState>[],
      verify: (_) => verifyNever(() => repository.delete(any())),
    );
  });
}
