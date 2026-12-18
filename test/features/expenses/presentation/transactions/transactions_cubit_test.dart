import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/features/expenses/data/expense.dart';
import 'package:paisa_pilot/features/expenses/data/expense_repository.dart';
import 'package:paisa_pilot/features/expenses/presentation/transactions/transactions_cubit.dart';
import 'package:paisa_pilot/features/expenses/presentation/transactions/transactions_state.dart';

import '../../../../helpers/fixtures.dart';

void main() {
  late MockExpenseRepository repository;
  late StreamController<ExpenseChange> changes;

  final swiggy = sampleExpense();
  final uber = sampleExpense(
    id: 'e2',
    merchant: 'Uber',
    amount: 230,
    category: ExpenseCategory.transport,
    spentAt: today.subtract(const Duration(days: 1)),
  );

  TransactionsCubit buildCubit() => TransactionsCubit(
    repository,
    searchDebounce: const Duration(milliseconds: 20),
    undoWindow: const Duration(milliseconds: 30),
  );

  void stubList(List<Expense> items, {bool hasMore = false}) => when(
    () => repository.list(
      limit: any(named: 'limit'),
      offset: any(named: 'offset'),
      query: any(named: 'query'),
      category: any(named: 'category'),
    ),
  ).thenAnswer((_) async => ExpensePage(items: items, hasMore: hasMore));

  setUp(() {
    registerFallbacks();
    repository = MockExpenseRepository();
    changes = StreamController<ExpenseChange>.broadcast();
    when(() => repository.changes).thenAnswer((_) => changes.stream);
    when(() => repository.delete(any())).thenAnswer((_) async {});
  });

  tearDown(() => changes.close());

  blocTest<TransactionsCubit, TransactionsState>(
    'loads the first page',
    setUp: () => stubList([swiggy, uber], hasMore: true),
    build: buildCubit,
    act: (cubit) => cubit.load(),
    expect: () => [
      const TransactionsState(),
      TransactionsState(
        status: TransactionsStatus.ready,
        items: [swiggy, uber],
        hasMore: true,
      ),
    ],
  );

  test('groups by day with daily totals', () {
    final state = TransactionsState(
      status: TransactionsStatus.ready,
      items: [
        swiggy,
        sampleExpense(id: 'e3', amount: 50),
        uber,
      ],
    );
    expect(state.days.map((d) => d.total), [500, 230]);
  });

  test('a daily total is rounded to 2 decimals', () {
    // 100.1 + 200.2 is 300.29999999999995 in floating point.
    final state = TransactionsState(
      items: [
        sampleExpense(id: 'a', amount: 100.1),
        sampleExpense(id: 'b', amount: 200.2),
      ],
    );
    expect(state.days.single.total, 300.3);
  });

  blocTest<TransactionsCubit, TransactionsState>(
    'search waits for typing to stop (one request, not three)',
    setUp: () => stubList([swiggy]),
    build: buildCubit,
    act: (cubit) => cubit
      ..search('s')
      ..search('sw')
      ..search('swiggy'),
    wait: const Duration(milliseconds: 60),
    verify: (cubit) {
      verify(
        () => repository.list(
          limit: 30,
          offset: any(named: 'offset'),
          query: 'swiggy',
          category: any(named: 'category'),
        ),
      ).called(1);
      expect(cubit.state.query, 'swiggy');
    },
  );

  blocTest<TransactionsCubit, TransactionsState>(
    'Undo puts the expense back and nothing is deleted',
    setUp: () => stubList([swiggy, uber]),
    build: buildCubit,
    act: (cubit) async {
      await cubit.load();
      cubit.delete('e1');
      expect(cubit.state.items, [uber]);
      cubit.undoDelete();
    },
    wait: const Duration(milliseconds: 60),
    verify: (cubit) {
      expect(cubit.state.items, [swiggy, uber]);
      verifyNever(() => repository.delete(any()));
    },
  );

  blocTest<TransactionsCubit, TransactionsState>(
    'deletes on the server only after the undo window closes',
    setUp: () => stubList([swiggy, uber]),
    build: buildCubit,
    act: (cubit) async {
      await cubit.load();
      cubit.delete('e1');
      verifyNever(() => repository.delete(any()));
    },
    wait: const Duration(milliseconds: 60),
    verify: (cubit) {
      verify(() => repository.delete('e1')).called(1);
      expect(cubit.state.items, [uber]);
    },
  );

  blocTest<TransactionsCubit, TransactionsState>(
    'loadMore appends the next page',
    setUp: () => stubList([swiggy], hasMore: true),
    build: buildCubit,
    act: (cubit) async {
      await cubit.load();
      stubList([uber]);
      await cubit.loadMore();
    },
    verify: (cubit) {
      expect(cubit.state.items, [swiggy, uber]);
      expect(cubit.state.hasMore, isFalse);
      verify(
        () => repository.list(
          limit: 30,
          offset: 1,
          query: any(named: 'query'),
          category: any(named: 'category'),
        ),
      ).called(1);
    },
  );

  blocTest<TransactionsCubit, TransactionsState>(
    'filtering by category reloads with that category',
    setUp: () => stubList([uber]),
    build: buildCubit,
    act: (cubit) => cubit.filterCategory(ExpenseCategory.transport),
    verify: (cubit) {
      expect(cubit.state.category, ExpenseCategory.transport);
      verify(
        () => repository.list(
          limit: 30,
          offset: any(named: 'offset'),
          query: any(named: 'query'),
          category: ExpenseCategory.transport,
        ),
      ).called(1);
    },
  );
}
