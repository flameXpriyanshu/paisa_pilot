import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/core/router/route_requests.dart';
import 'package:paisa_pilot/core/router/routes.dart';
import 'package:paisa_pilot/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:paisa_pilot/features/chat/presentation/bloc/chat_event.dart';
import 'package:paisa_pilot/features/chat/presentation/bloc/chat_state.dart';
import 'package:paisa_pilot/features/chat/presentation/screens/ask_screen.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/add_expense_cubit.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/add_expense_state.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/widgets/add_sheet.dart';
import 'package:paisa_pilot/features/expenses/presentation/transactions/screens/transactions_screen.dart';
import 'package:paisa_pilot/features/expenses/presentation/transactions/transactions_cubit.dart';
import 'package:paisa_pilot/features/expenses/presentation/transactions/transactions_request.dart';
import 'package:paisa_pilot/features/expenses/presentation/transactions/transactions_state.dart';

import '../../../helpers/fixtures.dart';

class _MockTransactionsCubit extends MockCubit<TransactionsState>
    implements TransactionsCubit {}

class _MockChatBloc extends MockBloc<ChatEvent, ChatState>
    implements ChatBloc {}

class _MockAddExpenseCubit extends MockCubit<AddExpenseState>
    implements AddExpenseCubit {}

void main() {
  setUpAll(() => registerFallbackValue(const ChatMessageSent('x')));

  test('ids are consumed once', () {
    final id = RouteRequests.newId();
    expect(RouteRequests.consume(id), isTrue);
    expect(RouteRequests.consume(id), isFalse);
    expect(RouteRequests.consume(null), isFalse);
    expect(RouteRequests.newId(), isNot(id));
  });

  test('transaction links carry the filter and a request id', () {
    final uri = Uri.parse(
      Routes.transactionsWith(
        category: ExpenseCategory.food,
        search: ' Swiggy ',
      ),
    );
    final request = TransactionsRequest.fromUri(uri)!;
    expect(uri.path, Routes.transactions);
    expect(request.category, ExpenseCategory.food);
    expect(request.query, 'Swiggy');
    // A plain tap on the tab is not a request.
    expect(TransactionsRequest.fromUri(Uri.parse('/transactions')), isNull);
  });

  testWidgets('Transactions applies a request once, not on every rebuild', (
    tester,
  ) async {
    final cubit = _MockTransactionsCubit();
    when(() => cubit.state).thenReturn(const TransactionsState());
    final request = TransactionsRequest.fromUri(
      Uri.parse(Routes.transactionsWith(category: ExpenseCategory.food)),
    );

    Widget screen(TransactionsRequest? request) => MaterialApp(
      home: BlocProvider<TransactionsCubit>.value(
        value: cubit,
        child: TransactionsScreen(request: request),
      ),
    );
    await tester.pumpWidget(screen(request));
    // Back on the tab later: same URL, same request.
    await tester.pumpWidget(screen(request));
    await tester.pumpWidget(screen(null));

    verify(
      () => cubit.showFiltered(category: ExpenseCategory.food, query: ''),
    ).called(1);
  });

  testWidgets('Ask sends a requested question once', (tester) async {
    final bloc = _MockChatBloc();
    when(() => bloc.state).thenReturn(const ChatState());
    final id = RouteRequests.newId();

    Widget screen() => MaterialApp(
      home: BlocProvider<ChatBloc>.value(
        value: bloc,
        child: AskScreen(question: 'Food spend this month', requestId: id),
      ),
    );
    await tester.pumpWidget(screen());
    await tester.pump();
    await tester.pumpWidget(screen());
    await tester.pump();

    verify(
      () => bloc.add(const ChatMessageSent('Food spend this month')),
    ).called(1);
  });

  testWidgets('the Add sheet sends a spoken sentence to the AI once', (
    tester,
  ) async {
    final cubit = _MockAddExpenseCubit();
    when(() => cubit.state).thenReturn(AddExpenseState(spentAt: today));
    when(() => cubit.extractFromText(any())).thenAnswer((_) async {});

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<AddExpenseCubit>.value(
            value: cubit,
            child: const AddSheet(initialText: '200 रुपये दाल और तेल'),
          ),
        ),
      ),
    );
    await tester.pump();

    verify(() => cubit.extractFromText('200 रुपये दाल और तेल')).called(1);
    // Still in the field, in case the AI call fails.
    expect(find.text('200 रुपये दाल और तेल'), findsOneWidget);
  });
}
