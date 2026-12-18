import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/core/network/api_failure.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/expenses/data/expense.dart';
import 'package:paisa_pilot/features/expenses/data/expense_repository.dart';
import 'package:paisa_pilot/features/expenses/presentation/home/home_cubit.dart';
import 'package:paisa_pilot/features/expenses/presentation/home/home_state.dart';
import 'package:paisa_pilot/features/settings/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/fixtures.dart';

void main() {
  late MockExpenseRepository repository;
  late StreamController<ExpenseChange> changes;
  // A real repository on in-memory preferences: the cubit must react to
  // the same `changes` stream the Settings screen triggers.
  late SettingsRepository settings;

  final summary = MonthSummary(
    month: DateTime(2026, 12),
    total: 12400,
    lastMonthTotal: 14700,
    expenseCount: 3,
    topCategories: const [
      CategoryTotal(category: ExpenseCategory.food, total: 4750),
    ],
  );
  final recent = [sampleExpense()];
  final loaded = HomeLoaded(summary: summary, recent: recent);

  void answerWithRecent() => when(
    () => repository.list(limit: 5),
  ).thenAnswer((_) async => ExpensePage(items: recent, hasMore: false));

  setUp(() async {
    registerFallbacks();
    SharedPreferences.setMockInitialValues({});
    settings = SettingsRepository(await SharedPreferences.getInstance());
    repository = MockExpenseRepository();
    changes = StreamController<ExpenseChange>.broadcast();
    when(() => repository.changes).thenAnswer((_) => changes.stream);
    when(() => repository.summary(any())).thenAnswer((_) async => summary);
  });

  tearDown(() => changes.close());

  blocTest<HomeCubit, HomeState>(
    'loads this month and the last 5 expenses',
    setUp: answerWithRecent,
    build: () => HomeCubit(repository, settings, clock: fixedClock),
    act: (cubit) => cubit.load(),
    expect: () => [const HomeLoading(), loaded],
    verify: (_) =>
        verify(() => repository.summary(DateTime(2026, 12))).called(1),
  );

  blocTest<HomeCubit, HomeState>(
    'no expenses at all means the empty state',
    setUp: () => when(
      () => repository.list(limit: 5),
    ).thenAnswer((_) async => const ExpensePage(items: [], hasMore: false)),
    build: () => HomeCubit(repository, settings, clock: fixedClock),
    act: (cubit) => cubit.load(),
    expect: () => [const HomeLoading(), const HomeEmpty()],
  );

  blocTest<HomeCubit, HomeState>(
    'shows the offline message when the network is down',
    setUp: () => when(
      () => repository.list(limit: 5),
    ).thenThrow(const ApiFailure(ApiFailureKind.offline)),
    build: () => HomeCubit(repository, settings, clock: fixedClock),
    act: (cubit) => cubit.load(),
    expect: () => [const HomeLoading(), HomeFailure(Strings.offline)],
  );

  blocTest<HomeCubit, HomeState>(
    'reloads quietly when an expense is saved elsewhere',
    setUp: answerWithRecent,
    build: () => HomeCubit(repository, settings, clock: fixedClock),
    seed: () => const HomeEmpty(),
    act: (_) =>
        changes.add(const ExpenseChange(ExpenseChangeType.created, 'e1')),
    wait: const Duration(milliseconds: 10),
    expect: () => [loaded],
  );

  blocTest<HomeCubit, HomeState>(
    'includes the budget saved in Settings',
    setUp: () async {
      answerWithRecent();
      await settings.setMonthlyBudget(20000);
    },
    build: () => HomeCubit(repository, settings, clock: fixedClock),
    act: (cubit) => cubit.load(),
    expect: () => [const HomeLoading(), loaded.withBudget(20000)],
  );

  blocTest<HomeCubit, HomeState>(
    'follows budget changes, ignoring other settings',
    setUp: answerWithRecent,
    build: () => HomeCubit(repository, settings, clock: fixedClock),
    act: (cubit) async {
      await cubit.load();
      await settings.setMonthlyBudget(20000);
      // Same budget: no new state, so the screen doesn't rebuild.
      await settings.setThemeMode(ThemeMode.dark);
      await settings.setMonthlyBudget(null);
    },
    wait: const Duration(milliseconds: 10),
    expect: () => [
      const HomeLoading(),
      loaded,
      loaded.withBudget(20000),
      loaded,
    ],
  );

  test('stops listening to Settings once closed', () async {
    answerWithRecent();
    final cubit = HomeCubit(repository, settings, clock: fixedClock);
    await cubit.load();
    await cubit.close();
    // Would throw "Cannot emit new states after calling close" if the
    // subscription were still alive.
    await settings.setMonthlyBudget(5000);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state, loaded);
  });
}
