import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/core/theme/app_theme.dart';
import 'package:paisa_pilot/core/widgets/slow_notice.dart';
import 'package:paisa_pilot/features/chat/presentation/widgets/agent_status_line.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/widgets/filling_in_details.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('SlowNotice appears only once the wait is long', (tester) async {
    await tester.pumpWidget(_app(const SlowNotice()));
    await tester.pump(const Duration(seconds: 5));
    expect(find.text(Strings.serverWakingUp), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(Motion.slow);
    expect(find.text(Strings.serverWakingUp), findsOneWidget);
  });

  testWidgets('FillingInDetails walks through its steps, then waits', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const FillingInDetails()));
    expect(find.text(Strings.fillingInDetails), findsOneWidget);

    await tester.pump(FillingInDetails.stepTime);
    await tester.pump(Motion.medium);
    expect(find.text(Strings.findingAmount), findsOneWidget);

    // Stops on the last step, and explains a slow server.
    await tester.pump(FillingInDetails.stepTime * 5);
    await tester.pump(Motion.slow);
    expect(find.text(Strings.almostDone), findsOneWidget);
    expect(find.text(Strings.serverWakingUp), findsOneWidget);
  });

  testWidgets('AgentStatusLine restarts the slow clock on a new status', (
    tester,
  ) async {
    await tester.pumpWidget(_app(AgentStatusLine(text: Strings.askThinking)));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpWidget(_app(const AgentStatusLine(text: 'Comparing…')));
    await tester.pump(const Duration(seconds: 5));
    expect(find.text(Strings.serverWakingUp), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(Motion.slow);
    expect(find.text(Strings.serverWakingUp), findsOneWidget);
  });
}
