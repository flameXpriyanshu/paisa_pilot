import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:paisa_pilot/features/chat/presentation/bloc/chat_event.dart';
import 'package:paisa_pilot/features/chat/presentation/bloc/chat_state.dart';
import 'package:paisa_pilot/features/chat/presentation/screens/ask_screen.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/add_expense_cubit.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/add_expense_state.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/expense_form_validator.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/screens/confirm_screen.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/widgets/add_sheet.dart';
import 'package:paisa_pilot/features/expenses/presentation/transactions/screens/transactions_screen.dart';
import 'package:paisa_pilot/features/expenses/presentation/transactions/transactions_cubit.dart';
import 'package:paisa_pilot/features/expenses/presentation/transactions/transactions_state.dart';

import '../helpers/fixtures.dart';

class _MockTransactionsCubit extends MockCubit<TransactionsState>
    implements TransactionsCubit {}

class _MockAddExpenseCubit extends MockCubit<AddExpenseState>
    implements AddExpenseCubit {}

class _MockChatBloc extends MockBloc<ChatEvent, ChatState>
    implements ChatBloc {}

/// Phone and tablet widths, light and dark: every screen must lay out
/// without overflow or layout errors in all four.
const _sizes = {'phone': Size(390, 844), 'tablet': Size(1200, 900)};

/// Renders [screen] under each size and brightness and fails on any
/// framework error (overflow, unbounded constraints, …).
Future<void> _pumpEverywhere(
  WidgetTester tester,
  Widget Function() screen,
) async {
  for (final size in _sizes.values) {
    for (final brightness in Brightness.values) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          // A fresh tree each time, so BlocBuilders read the new state.
          key: UniqueKey(),
          theme: ThemeData(brightness: brightness),
          home: screen(),
        ),
      );
      // Skeleton shimmer and spinners animate forever, so pump a few
      // frames instead of pumpAndSettle.
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    }
  }
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('Transactions renders skeleton and day groups', (tester) async {
    final cubit = _MockTransactionsCubit();

    when(() => cubit.state).thenReturn(const TransactionsState());
    await _pumpEverywhere(
      tester,
      () => BlocProvider<TransactionsCubit>.value(
        value: cubit,
        child: const TransactionsScreen(),
      ),
    );

    when(() => cubit.state).thenReturn(
      TransactionsState(
        status: TransactionsStatus.ready,
        loadingMore: true,
        items: [
          sampleExpense(),
          sampleExpense(id: 'e2', merchant: 'Uber', spentAt: DateTime(2026)),
        ],
      ),
    );
    await _pumpEverywhere(
      tester,
      () => BlocProvider<TransactionsCubit>.value(
        value: cubit,
        child: const TransactionsScreen(),
      ),
    );
    expect(find.text('Swiggy'), findsOneWidget);
    expect(find.text('Uber'), findsOneWidget);
  });

  testWidgets('Add sheet shows the three ways to add', (tester) async {
    final cubit = _MockAddExpenseCubit();
    when(() => cubit.state).thenReturn(
      AddExpenseState(
        spentAt: today,
        status: AddExpenseStatus.failure,
        message: Strings.readFailed,
      ),
    );
    await _pumpEverywhere(
      tester,
      () => Scaffold(
        body: BlocProvider<AddExpenseCubit>.value(
          value: cubit,
          child: const AddSheet(),
        ),
      ),
    );
    expect(find.text(Strings.typeASentence), findsOneWidget);
    expect(find.text(Strings.scanReceipt), findsOneWidget);
    expect(find.text(Strings.enterManually), findsOneWidget);
    expect(find.text(Strings.readFailed), findsOneWidget);
  });

  testWidgets('Confirm shows low-confidence badges and inline errors', (
    tester,
  ) async {
    final cubit = _MockAddExpenseCubit();
    when(() => cubit.state).thenReturn(
      AddExpenseState(
        spentAt: today,
        status: AddExpenseStatus.ready,
        typedText: '250 auto rickshaw',
        amountText: '250',
        lowConfidence: const {ExpenseField.amount, ExpenseField.category},
        errors: {ExpenseField.paymentMode: Strings.paymentModeInvalid},
      ),
    );
    await _pumpEverywhere(
      tester,
      () => BlocProvider<AddExpenseCubit>.value(
        value: cubit,
        child: const ConfirmScreen(),
      ),
    );
    expect(find.text(Strings.checkThis), findsNWidgets(2));
    expect(find.text(Strings.paymentModeInvalid), findsOneWidget);
    expect(find.text(Strings.save), findsOneWidget);
  });

  testWidgets('Ask renders suggestions, then a streaming chat', (tester) async {
    final bloc = _MockChatBloc();

    when(() => bloc.state).thenReturn(const ChatState());
    await _pumpEverywhere(
      tester,
      () => BlocProvider<ChatBloc>.value(value: bloc, child: const AskScreen()),
    );
    expect(find.text(Strings.askChips.first), findsOneWidget);

    when(() => bloc.state).thenReturn(
      ChatState(
        status: ChatStatus.streaming,
        statusText: Strings.askThinking,
        messages: [
          const ChatMessage.user('Food spend this month'),
          ChatMessage(
            role: ChatRole.assistant,
            text: 'You spent ₹450 on food.',
            expenses: [sampleExpense()],
          ),
        ],
      ),
    );
    await _pumpEverywhere(
      tester,
      () => BlocProvider<ChatBloc>.value(value: bloc, child: const AskScreen()),
    );
    expect(find.text('You spent ₹450 on food.'), findsOneWidget);
    expect(find.text(Strings.askThinking), findsOneWidget);
  });
}
