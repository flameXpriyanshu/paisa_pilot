import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/core/widgets/error_retry.dart';
import 'package:paisa_pilot/features/expenses/data/expense_repository.dart';
import 'package:paisa_pilot/features/expenses/presentation/home/home_cubit.dart';
import 'package:paisa_pilot/features/expenses/presentation/home/home_state.dart';
import 'package:paisa_pilot/features/settings/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_network.dart';
import '../helpers/fixtures.dart';

/// Home with no internet: the real repository and error mapping, a fake
/// network underneath.
void main() {
  late FakeNetwork net;
  late HomeCubit cubit;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    net = FakeNetwork()
      ..responses['/summary'] = summaryJson
      ..responses['/expenses'] = pageJson([expenseJson()]);
    cubit = HomeCubit(
      ExpenseRepository(net.dio),
      SettingsRepository(await SharedPreferences.getInstance()),
      clock: fixedClock,
    );
  });

  tearDown(() async {
    Strings.language = 'en';
    await cubit.close();
  });

  test('offline: the error says so (EN), Retry loads once back', () async {
    net.online = false;
    await cubit.load();
    expect(cubit.state, HomeFailure(Strings.offline));
    expect(Strings.offline, contains('offline'));

    net.online = true;
    await cubit.load();
    expect(cubit.state, isA<HomeLoaded>());
  });

  test('offline in Hindi: the message is Hindi', () async {
    Strings.language = 'hi';
    net.online = false;
    await cubit.load();
    final message = (cubit.state as HomeFailure).message;
    expect(message, Strings.offline);
    expect(message, isNot(contains('offline')));
  });

  test('a failed background refresh keeps the data on screen', () async {
    await cubit.load();
    final loaded = cubit.state;
    net.online = false;
    await cubit.refresh();
    expect(cubit.state, loaded);
  });

  test('a server error (500) is a friendly message, not a crash', () async {
    net.statusFor['/summary'] = 500;
    await cubit.load();
    expect(cubit.state, HomeFailure(Strings.serverError));
  });

  for (final language in ['en', 'hi']) {
    testWidgets('the error view has a Retry button ($language)', (
      tester,
    ) async {
      Strings.language = language;
      var retried = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ErrorRetry(
              message: Strings.offline,
              onRetry: () => retried++,
            ),
          ),
        ),
      );
      expect(find.text(Strings.offline), findsOneWidget);
      await tester.tap(find.text(Strings.retry));
      expect(retried, 1);
    });
  }
}
