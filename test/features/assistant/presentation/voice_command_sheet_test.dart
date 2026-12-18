import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/di/injection.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/core/voice/voice_service.dart';
import 'package:paisa_pilot/features/assistant/data/command_repository.dart';
import 'package:paisa_pilot/features/assistant/data/voice_command.dart';
import 'package:paisa_pilot/features/assistant/presentation/voice_command_cubit.dart';
import 'package:paisa_pilot/features/assistant/presentation/voice_command_flow.dart';
import 'package:paisa_pilot/features/assistant/presentation/voice_command_sheet.dart';
import 'package:paisa_pilot/features/assistant/presentation/widgets/command_text_field.dart';
import 'package:paisa_pilot/features/settings/presentation/cubit/language_cubit.dart';
import 'package:paisa_pilot/features/settings/presentation/cubit/theme_cubit.dart';

import '../../../helpers/fake_voice_service.dart';

class _MockCommandRepository extends Mock implements CommandRepository {}

class _MockThemeCubit extends MockCubit<ThemeMode> implements ThemeCubit {}

class _MockLanguageCubit extends MockCubit<String> implements LanguageCubit {}

void main() {
  late _MockCommandRepository repository;
  late _MockThemeCubit theme;
  late _MockLanguageCubit language;

  setUpAll(() => registerFallbackValue(ThemeMode.light));

  setUp(() {
    repository = _MockCommandRepository();
    theme = _MockThemeCubit();
    language = _MockLanguageCubit();
    when(() => theme.state).thenReturn(ThemeMode.light);
    when(() => theme.setThemeMode(any())).thenAnswer((_) async {});
    when(() => language.state).thenReturn('en');
    when(() => language.setLanguage(any())).thenAnswer((_) async {});
    when(() => repository.classify(any())).thenAnswer(
      (invocation) async => VoiceCommand(
        VoiceAction.unknown,
        text: invocation.positionalArguments.first as String,
      ),
    );
    getIt.registerFactory<VoiceCommandCubit>(
      () => VoiceCommandCubit(repository),
    );
  });

  tearDown(() async {
    Strings.language = 'en';
    Strings.voiceGender = 'female';
    await getIt.reset();
  });

  /// A tiny app: Home with a button that opens the voice sheet, and pages
  /// that print the URL they were opened with.
  Future<GoRouter> pumpApp(WidgetTester tester) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => openVoiceCommand(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/transactions',
          builder: (_, state) => Text('page ${state.uri}'),
        ),
        GoRoute(
          path: '/ask',
          builder: (_, state) => Text('ask ${state.uri.queryParameters['q']}'),
        ),
        GoRoute(path: '/settings', builder: (_, _) => const Text('settings')),
      ],
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>.value(value: theme),
          BlocProvider<LanguageCubit>.value(value: language),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return router;
  }

  /// Lets the sheet show its success line, close, and run the command.
  Future<void> finish(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(VoiceCommandSheet.successPause);
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(CommandTextField), text);
    await tester.testTextInput.receiveAction(TextInputAction.go);
  }

  testWidgets('typing a command runs it after the sheet closes', (
    tester,
  ) async {
    when(() => repository.classify('show swiggy transactions')).thenAnswer(
      (_) async => const VoiceCommand(
        VoiceAction.showTransactions,
        text: 'show swiggy transactions',
        search: 'Swiggy',
      ),
    );
    final router = await pumpApp(tester);
    // No VoiceService registered: typing still works.
    expect(find.text(Strings.commandMicOff), findsOneWidget);

    await type(tester, 'show swiggy transactions');
    await tester.pump();
    expect(
      find.text('${Strings.commandShowingFiltered('Swiggy')}…'),
      findsOneWidget,
    );

    await finish(tester);
    final uri = router.routeInformationProvider.value.uri;
    expect(uri.path, '/transactions');
    expect(uri.queryParameters['q'], 'Swiggy');
    expect(uri.queryParameters['req'], isNotEmpty);
    expect(find.byType(VoiceCommandSheet), findsNothing);
  });

  testWidgets('a question opens Ask with it', (tester) async {
    final router = await pumpApp(tester);
    await type(tester, 'How much did I spend this month?');
    await finish(tester);
    expect(router.routeInformationProvider.value.uri.path, '/ask');
    expect(find.text('ask How much did I spend this month?'), findsOneWidget);
  });

  testWidgets('a suggestion chip runs at once, without the server', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Dark mode'));
    await finish(tester);
    verify(() => theme.setThemeMode(ThemeMode.dark)).called(1);
    verifyNever(() => repository.classify(any()));
  });

  testWidgets('nonsense says sorry and stays open', (tester) async {
    final router = await pumpApp(tester);
    await type(tester, 'blah blah');
    await finish(tester);
    expect(find.text(Strings.commandNotUnderstood), findsOneWidget);
    expect(find.byType(VoiceCommandSheet), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, '/home');
  });

  testWidgets('speaks Hindi, with verbs that match the voice', (tester) async {
    Strings.language = 'hi';
    final voice = FakeVoiceService();
    getIt.registerSingleton<VoiceService>(voice);
    await pumpApp(tester);

    expect(find.text('बताइए, क्या करना है?'), findsOneWidget);
    // Opening the sheet starts listening.
    expect(voice.startCount, 1);
    expect(find.text('सुन रही हूँ…'), findsOneWidget);

    voice
      ..soundLevel(0.8)
      ..hear('डार्क');
    await tester.pump();
    expect(find.text('“डार्क”'), findsOneWidget);

    voice.hear('डार्क मोड', isFinal: true);
    await finish(tester);
    verify(() => theme.setThemeMode(ThemeMode.dark)).called(1);
    expect(voice.spoken, ['डार्क मोड चालू कर दिया']);
  });

  testWidgets('a male voice says "सुन रहा हूँ"', (tester) async {
    Strings.language = 'hi';
    Strings.voiceGender = 'male';
    getIt.registerSingleton<VoiceService>(FakeVoiceService());
    await pumpApp(tester);
    expect(find.text('सुन रहा हूँ…'), findsOneWidget);
  });

  testWidgets('tapping the orb while listening goes with the words so far', (
    tester,
  ) async {
    final voice = FakeVoiceService();
    getIt.registerSingleton<VoiceService>(voice);
    final router = await pumpApp(tester);

    voice.hear('my transactions');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(Strings.voiceStopListening));
    await finish(tester);

    expect(voice.stopListeningCount, greaterThan(0));
    expect(router.routeInformationProvider.value.uri.path, '/transactions');
    expect(voice.spoken, [Strings.commandOpeningTransactions]);
  });

  testWidgets('a denied mic offers typing instead', (tester) async {
    getIt.registerSingleton<VoiceService>(
      FakeVoiceService()..available = false,
    );
    await pumpApp(tester);
    expect(find.text(Strings.commandMicOff), findsOneWidget);
    expect(find.byType(CommandTextField), findsOneWidget);
  });
}
