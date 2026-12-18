import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/di/injection.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/core/voice/voice_service.dart';
import 'package:paisa_pilot/core/widgets/voice_input_button.dart';
import 'package:paisa_pilot/features/chat/presentation/widgets/chat_input_bar.dart';

import '../../../../helpers/fake_voice_service.dart';

void main() {
  late FakeVoiceService voice;
  late TextEditingController controller;
  late int sent;
  late int changed;

  setUp(() {
    voice = FakeVoiceService();
    getIt.registerSingleton<VoiceService>(voice);
    controller = TextEditingController();
    sent = 0;
    changed = 0;
  });
  tearDown(() => getIt.reset());

  Future<void> pumpBar(WidgetTester tester, {bool streaming = false}) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: ChatInputBar(
              controller: controller,
              streaming: streaming,
              onChanged: () => changed++,
              onSend: () => sent++,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> speak(WidgetTester tester, String question) async {
    await tester.tap(find.byType(VoiceInputButton));
    await tester.pump();
    voice.hear(question, isFinal: true);
    await tester.pump();
  }

  testWidgets('sends a spoken question as soon as the user stops', (
    tester,
  ) async {
    await pumpBar(tester);
    await speak(tester, 'Food spend this month');
    expect(controller.text, 'Food spend this month');
    expect(sent, 1);
  });

  testWidgets('keeps a spoken question while an answer streams', (
    tester,
  ) async {
    await pumpBar(tester, streaming: true);
    await speak(tester, 'Biggest expense last week');
    expect(controller.text, 'Biggest expense last week');
    expect(sent, 0);
    expect(changed, 1);
  });

  IconButton sendButton(WidgetTester tester) => tester.widget<IconButton>(
    find.widgetWithIcon(IconButton, Icons.arrow_upward_rounded),
  );

  testWidgets('live words turn Send on before the user stops talking', (
    tester,
  ) async {
    await pumpBar(tester);
    expect(sendButton(tester).onPressed, isNull);

    await tester.tap(find.byType(VoiceInputButton));
    await tester.pump();
    voice.hear('Food spend'); // partial, still listening
    await tester.pump();

    expect(controller.text, 'Food spend');
    expect(sendButton(tester).onPressed, isNotNull);
  });

  testWidgets('Send while listening sends now and stops the mic', (
    tester,
  ) async {
    // Like Ask: sending clears the field.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatInputBar(
            controller: controller,
            streaming: false,
            onChanged: () {},
            onSend: () {
              sent++;
              controller.clear();
            },
          ),
        ),
      ),
    );
    await tester.tap(find.byType(VoiceInputButton));
    await tester.pump();
    voice.hear('Biggest expense');
    await tester.pump();

    await tester.tap(find.byTooltip(Strings.send));
    await tester.pump();
    expect(sent, 1);
    expect(voice.stopListeningCount, 1);

    // Late words from the recognizer are dropped, not typed back or sent.
    voice.hear('Biggest expense last week', isFinal: true);
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(sent, 1);
  });
}
