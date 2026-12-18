import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/di/injection.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/core/voice/voice_service.dart';
import 'package:paisa_pilot/core/widgets/app_snack_bar.dart';
import 'package:paisa_pilot/core/widgets/speak_button.dart';
import 'package:paisa_pilot/core/widgets/voice_input_button.dart';

import '../../helpers/fake_voice_service.dart';

Widget wrap(Widget child) => MaterialApp(
  scaffoldMessengerKey: rootMessengerKey,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  late FakeVoiceService voice;

  setUp(() => voice = FakeVoiceService());
  tearDown(() => getIt.reset());

  void registerVoice() => getIt.registerSingleton<VoiceService>(voice);

  group('VoiceInputButton', () {
    testWidgets('is hidden when no voice service is registered', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(VoiceInputButton(controller: TextEditingController())),
      );
      expect(find.byType(IconButton), findsNothing);
    });

    testWidgets('tap listens and live words fill the field', (tester) async {
      registerVoice();
      final controller = TextEditingController();
      String? finalText;
      await tester.pumpWidget(
        wrap(
          VoiceInputButton(
            controller: controller,
            onFinal: (text) => finalText = text,
          ),
        ),
      );
      expect(find.byTooltip(Strings.voiceSpeakHindi), findsOneWidget);

      await tester.tap(find.byType(IconButton));
      await tester.pump();
      expect(voice.startCount, 1);
      expect(voice.listenLocale, 'hi-IN');
      expect(find.byTooltip(Strings.voiceStopListening), findsOneWidget);

      voice.hear('आज ऑटो में');
      await tester.pump();
      expect(controller.text, 'आज ऑटो में');
      expect(controller.selection.baseOffset, controller.text.length);
      expect(finalText, isNull);

      voice.hear('आज ऑटो में 250 रुपये दिए', isFinal: true);
      await tester.pump();
      expect(controller.text, 'आज ऑटो में 250 रुपये दिए');
      expect(finalText, 'आज ऑटो में 250 रुपये दिए');
      expect(find.byTooltip(Strings.voiceSpeakHindi), findsOneWidget);
    });

    testWidgets('adds speech after text already in the field', (tester) async {
      registerVoice();
      final controller = TextEditingController(text: 'Food ');
      await tester.pumpWidget(
        wrap(VoiceInputButton(controller: controller, locale: 'en-IN')),
      );
      expect(find.byTooltip(Strings.voiceSpeakEnglish), findsOneWidget);

      await tester.tap(find.byType(IconButton));
      await tester.pump();
      voice.hear('this month', isFinal: true);
      await tester.pump();
      expect(controller.text, 'Food this month');
    });

    testWidgets('a second tap stops listening', (tester) async {
      registerVoice();
      await tester.pumpWidget(
        wrap(VoiceInputButton(controller: TextEditingController())),
      );
      await tester.tap(find.byType(IconButton));
      await tester.pump();
      await tester.tap(find.byType(IconButton));
      await tester.pump();
      expect(voice.stopListeningCount, 1);
      expect(find.byTooltip(Strings.voiceSpeakHindi), findsOneWidget);
    });

    testWidgets('explains when speech is not available', (tester) async {
      registerVoice();
      voice.available = false;
      await tester.pumpWidget(
        wrap(VoiceInputButton(controller: TextEditingController())),
      );
      await tester.tap(find.byType(IconButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(voice.startCount, 0);
      expect(find.text(Strings.voiceUnavailable), findsOneWidget);
    });
  });

  group('SpeakButton', () {
    testWidgets('is hidden when no voice service is registered', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const SpeakButton(text: 'Hello')));
      expect(find.byType(IconButton), findsNothing);
    });

    testWidgets('reads the text aloud and can stop', (tester) async {
      registerVoice();
      await tester.pumpWidget(
        wrap(const SpeakButton(text: '**₹450** on food')),
      );

      await tester.tap(find.byTooltip(Strings.voiceReadAloud));
      await tester.pump();
      expect(voice.spoken, ['**₹450** on food']);
      expect(find.byTooltip(Strings.voiceStopReading), findsOneWidget);

      await tester.tap(find.byTooltip(Strings.voiceStopReading));
      await tester.pump();
      expect(voice.stopSpeakingCount, 1);
      expect(find.byTooltip(Strings.voiceReadAloud), findsOneWidget);
    });

    testWidgets('turns back into a speaker when the voice ends', (
      tester,
    ) async {
      registerVoice();
      await tester.pumpWidget(wrap(const SpeakButton(text: 'Hello')));
      await tester.tap(find.byType(IconButton));
      await tester.pump();
      voice.finishSpeaking();
      await tester.pump();
      expect(find.byTooltip(Strings.voiceReadAloud), findsOneWidget);
    });
  });
}
