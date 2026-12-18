import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/expenses/data/expense.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/add_expense_cubit.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/add_expense_state.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/screens/confirm_screen.dart';

import '../../../../helpers/fixtures.dart';

class _MockAddExpenseCubit extends MockCubit<AddExpenseState>
    implements AddExpenseCubit {}

void main() {
  late _MockAddExpenseCubit cubit;

  setUp(() => cubit = _MockAddExpenseCubit());

  Future<void> pumpConfirm(WidgetTester tester, AddExpenseState state) async {
    when(() => cubit.state).thenReturn(state);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<AddExpenseCubit>.value(
          value: cubit,
          child: const ConfirmScreen(),
        ),
      ),
    );
  }

  testWidgets('AI note is marked and a missing shop is asked for', (
    tester,
  ) async {
    await pumpConfirm(
      tester,
      AddExpenseState(
        spentAt: today,
        status: AddExpenseStatus.ready,
        source: ExpenseSource.text,
        typedText: '200 rupees on dal and tel',
        amountText: '200',
        category: ExpenseCategory.groceries,
        note: 'Dal and oil',
        noteFromAi: true,
      ),
    );

    expect(find.text(Strings.confirmMerchantAsk), findsOneWidget);
    expect(find.text('Dal and oil'), findsOneWidget);
    // One pill on the "You typed" card, one on the note.
    expect(find.text(Strings.filledByAi), findsNWidgets(2));
    // Adding, not editing: no Delete.
    expect(find.byTooltip(Strings.confirmDeleteTooltip), findsNothing);
  });

  testWidgets('edit mode deletes only after the user confirms', (tester) async {
    when(() => cubit.delete()).thenAnswer((_) async {});
    await pumpConfirm(
      tester,
      AddExpenseState(
        spentAt: today,
        status: AddExpenseStatus.ready,
        editing: sampleExpense(),
        amountText: '450',
        merchant: 'Swiggy',
      ),
    );

    // Cancel keeps the expense.
    await tester.tap(find.byTooltip(Strings.confirmDeleteTooltip));
    await tester.pumpAndSettle();
    expect(find.text(Strings.confirmDeleteQuestion), findsOneWidget);
    await tester.tap(find.text(Strings.cancel));
    await tester.pumpAndSettle();
    verifyNever(() => cubit.delete());

    // Delete goes through the cubit.
    await tester.tap(find.byTooltip(Strings.confirmDeleteTooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.confirmDelete));
    await tester.pumpAndSettle();
    verify(() => cubit.delete()).called(1);
  });
}
