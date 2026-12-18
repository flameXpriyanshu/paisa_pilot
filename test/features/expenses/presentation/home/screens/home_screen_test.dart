import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/auth/data/auth_repository.dart';
import 'package:paisa_pilot/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:paisa_pilot/features/auth/presentation/cubit/auth_state.dart';
import 'package:paisa_pilot/features/expenses/data/expense.dart';
import 'package:paisa_pilot/features/expenses/presentation/home/home_cubit.dart';
import 'package:paisa_pilot/features/expenses/presentation/home/home_state.dart';
import 'package:paisa_pilot/features/expenses/presentation/home/screens/home_screen.dart';
import 'package:paisa_pilot/features/expenses/presentation/home/widgets/budget_panel.dart';
import 'package:paisa_pilot/features/expenses/presentation/home/widgets/daily_spend_section.dart';
import 'package:paisa_pilot/features/expenses/presentation/home/widgets/insight_tiles_row.dart';
import 'package:paisa_pilot/features/expenses/presentation/home/widgets/month_hero_card.dart';

import '../../../../../helpers/fixtures.dart';

class MockAuthCubit extends MockCubit<AuthState> implements AuthCubit {}

class MockHomeCubit extends MockCubit<HomeState> implements HomeCubit {}

/// A month as the current server sends it: every chart field filled in.
final _summary = MonthSummary(
  month: DateTime(2026, 12),
  total: 12400,
  lastMonthTotal: 14700,
  expenseCount: 12,
  topCategories: const [
    CategoryTotal(category: ExpenseCategory.food, total: 6200),
    CategoryTotal(category: ExpenseCategory.transport, total: 3100),
    CategoryTotal(category: ExpenseCategory.shopping, total: 1900),
  ],
  categories: const [
    CategoryTotal(category: ExpenseCategory.food, total: 6200),
    CategoryTotal(category: ExpenseCategory.transport, total: 3100),
    CategoryTotal(category: ExpenseCategory.shopping, total: 1900),
    CategoryTotal(category: ExpenseCategory.bills, total: 1200),
  ],
  daily: [
    for (var day = 1; day <= 17; day++)
      DailyTotal(
        date: DateTime(2026, 12, day),
        total: day == 15 ? 2600.5 : (day.isEven ? 450 : 0),
      ),
  ],
  dailyAverage: 729.41,
  highestDay: DailyTotal(date: DateTime(2026, 12, 15), total: 2600.5),
);

/// The same month from an older server: no chart fields.
final _oldServerSummary = MonthSummary(
  month: _summary.month,
  total: _summary.total,
  lastMonthTotal: _summary.lastMonthTotal,
  expenseCount: _summary.expenseCount,
  topCategories: _summary.topCategories,
);

void main() {
  late MockAuthCubit auth;
  late MockHomeCubit home;

  final loaded = HomeLoaded(summary: _summary, recent: [sampleExpense()]);

  setUp(() {
    auth = MockAuthCubit();
    home = MockHomeCubit();
    when(() => auth.state).thenReturn(
      const AuthAuthenticated(AppUser(uid: 'u1', displayName: 'Priya Sharma')),
    );
  });

  Future<void> pumpHome(
    WidgetTester tester,
    Size size, {
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: brightness),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<AuthCubit>.value(value: auth),
            BlocProvider<HomeCubit>.value(value: home),
          ],
          child: const HomeScreen(),
        ),
      ),
    );
    // Lets the count-up, chart and fade-in animations finish (no
    // pumpAndSettle: the loading shimmer never settles).
    await tester.pump(const Duration(seconds: 1));
  }

  for (final (name, size) in [
    ('phone', const Size(390, 844)),
    ('tablet', const Size(820, 1180)),
    ('desktop', const Size(1280, 800)),
  ]) {
    for (final brightness in Brightness.values) {
      testWidgets('shows the month, insights, charts and recent on a $name '
          '(${brightness.name})', (tester) async {
        when(() => home.state).thenReturn(loaded);
        await pumpHome(tester, size, brightness: brightness);

        expect(find.text(Strings.greeting('Priya')), findsOneWidget);
        // The voice assistant's mic sits in the header.
        expect(find.byTooltip(Strings.commandButton), findsOneWidget);
        expect(find.text(Strings.spentIn('December')), findsOneWidget);
        // The donut's middle shows the total too, so look in the hero.
        expect(
          find.descendant(
            of: find.byType(MonthHeroCard),
            matching: find.text('₹12,400'),
          ),
          findsOneWidget,
        );
        expect(find.text(Strings.lessThanLastMonth('₹2,300')), findsOneWidget);
        expect(find.text(Strings.homeSetBudget), findsOneWidget);
        // Insight tiles.
        expect(find.text(Strings.homeDailyAverage), findsOneWidget);
        expect(find.text('₹729'), findsOneWidget);
        expect(find.text('15 Dec'), findsOneWidget);
        expect(find.text(Strings.homeOverDays(17)), findsOneWidget);
        // Charts: every category in the legend with its share.
        expect(find.text(Strings.homeThisMonth), findsOneWidget);
        expect(find.text(Strings.homeWhereItWent), findsOneWidget);
        expect(find.text('Food'), findsOneWidget);
        expect(find.text('50%'), findsOneWidget);
        expect(find.text('Bills'), findsOneWidget);
        expect(find.text('Swiggy'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('shows what is left of the budget', (tester) async {
    when(() => home.state).thenReturn(loaded.withBudget(20000));
    await pumpHome(tester, const Size(390, 844));

    expect(find.byType(BudgetPanel), findsOneWidget);
    expect(
      find.text(Strings.homeBudgetLeft('₹7,600', '₹20,000')),
      findsOneWidget,
    );
    // ₹7,600 over the 15 days left in December (17th to 31st).
    expect(find.text(Strings.homeBudgetPerDay('₹506', 15)), findsOneWidget);
    expect(find.text('62%'), findsOneWidget);
    expect(find.text(Strings.homeSetBudget), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('warns when the budget is exceeded', (tester) async {
    when(() => home.state).thenReturn(loaded.withBudget(10000));
    await pumpHome(tester, const Size(390, 844));

    expect(find.text(Strings.homeBudgetOver('₹2,400')), findsOneWidget);
    expect(find.text('124%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a category shows its amount in the donut', (
    tester,
  ) async {
    when(() => home.state).thenReturn(loaded);
    await pumpHome(tester, const Size(390, 844));

    // Before: only the legend shows ₹3,100.
    expect(find.text('₹3,100'), findsOneWidget);
    await tester.ensureVisible(find.text('Transport'));
    await tester.tap(find.text('Transport'));
    await tester.pump(const Duration(milliseconds: 300));
    // After: the donut's middle shows it too.
    expect(find.text('₹3,100'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('an older server still shows the hero and top categories', (
    tester,
  ) async {
    when(() => home.state).thenReturn(
      HomeLoaded(summary: _oldServerSummary, recent: [sampleExpense()]),
    );
    await pumpHome(tester, const Size(390, 844));

    expect(find.text(Strings.spentIn('December')), findsOneWidget);
    expect(find.byType(InsightTilesRow), findsNothing);
    expect(find.byType(DailySpendSection), findsNothing);
    // The donut falls back to the top 3 categories.
    expect(find.text(Strings.homeWhereItWent), findsOneWidget);
    expect(find.text('Shopping'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading shows the skeleton without errors', (tester) async {
    when(() => home.state).thenReturn(const HomeLoading());
    await pumpHome(tester, const Size(390, 844));
    expect(find.byType(MonthHeroCard), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty month offers to add the first expense', (tester) async {
    when(() => home.state).thenReturn(const HomeEmpty());
    await pumpHome(tester, const Size(390, 844));
    expect(find.text(Strings.homeEmpty), findsOneWidget);
    expect(find.text(Strings.addFirstExpense), findsOneWidget);
  });

  testWidgets('failure shows Retry, which reloads', (tester) async {
    when(() => home.state).thenReturn(HomeFailure(Strings.offline));
    when(() => home.load()).thenAnswer((_) async {});
    await pumpHome(tester, const Size(390, 844));
    await tester.tap(find.text(Strings.retry));
    verify(() => home.load()).called(1);
  });
}
