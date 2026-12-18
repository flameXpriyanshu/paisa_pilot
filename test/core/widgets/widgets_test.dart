import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/core/widgets/amount_text.dart';
import 'package:paisa_pilot/core/widgets/empty_state.dart';
import 'package:paisa_pilot/core/widgets/error_retry.dart';
import 'package:paisa_pilot/core/widgets/expense_tile.dart';
import 'package:paisa_pilot/core/widgets/section_header.dart';

Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('AmountText shows rupees with Indian grouping', (tester) async {
    await tester.pumpWidget(wrap(const AmountText(120000)));
    expect(find.text('₹1,20,000'), findsOneWidget);
  });

  testWidgets('EmptyState shows its message and action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      wrap(
        EmptyState(
          message: Strings.homeEmpty,
          actionLabel: Strings.addFirstExpense,
          onAction: () => tapped = true,
        ),
      ),
    );
    expect(find.text(Strings.homeEmpty), findsOneWidget);
    await tester.tap(find.text(Strings.addFirstExpense));
    expect(tapped, isTrue);
  });

  testWidgets('ErrorRetry calls onRetry', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      wrap(ErrorRetry(message: Strings.offline, onRetry: () => retried = true)),
    );
    await tester.tap(find.text(Strings.retry));
    expect(retried, isTrue);
  });

  testWidgets('ExpenseTile shows merchant and amount', (tester) async {
    await tester.pumpWidget(
      wrap(
        const ExpenseTile(
          merchant: 'Swiggy',
          amount: 450,
          category: ExpenseCategory.food,
        ),
      ),
    );
    expect(find.text('Swiggy'), findsOneWidget);
    expect(find.text('₹450'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
  });

  testWidgets('ExpenseTile is tappable', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      wrap(
        ExpenseTile(
          merchant: 'Uber',
          amount: 250,
          category: ExpenseCategory.transport,
          subtitle: 'Transport · 15 Dec 2026',
          onTap: () => tapped = true,
        ),
      ),
    );
    expect(find.text('Transport · 15 Dec 2026'), findsOneWidget);
    await tester.tap(find.text('Uber'));
    expect(tapped, isTrue);
  });

  testWidgets('EmptyState shows an optional title', (tester) async {
    await tester.pumpWidget(
      wrap(
        EmptyState(title: Strings.homeEmptyTitle, message: Strings.homeEmpty),
      ),
    );
    expect(find.text(Strings.homeEmptyTitle), findsOneWidget);
  });

  testWidgets('SectionHeader shows its action only with a callback', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      wrap(
        SectionHeader(
          title: Strings.recent,
          actionLabel: Strings.seeAll,
          onAction: () => tapped = true,
        ),
      ),
    );
    await tester.tap(find.text(Strings.seeAll));
    expect(tapped, isTrue);

    await tester.pumpWidget(
      wrap(SectionHeader(title: Strings.recent, actionLabel: Strings.seeAll)),
    );
    expect(find.text(Strings.seeAll), findsNothing);
  });
}
