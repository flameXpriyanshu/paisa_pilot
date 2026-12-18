import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/core/voice/voice_service.dart';
import 'package:paisa_pilot/features/auth/data/auth_repository.dart';
import 'package:paisa_pilot/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:paisa_pilot/features/auth/presentation/cubit/auth_state.dart';
import 'package:paisa_pilot/features/settings/data/settings_repository.dart';
import 'package:paisa_pilot/features/settings/presentation/cubit/language_cubit.dart';
import 'package:paisa_pilot/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:paisa_pilot/features/settings/presentation/screens/settings_screen.dart';
import 'package:paisa_pilot/features/settings/presentation/widgets/voice_language_selector.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthCubit extends MockCubit<AuthState> implements AuthCubit {}

class _MockThemeCubit extends MockCubit<ThemeMode> implements ThemeCubit {}

class _MockLanguageCubit extends MockCubit<String> implements LanguageCubit {}

class _MockVoiceService extends Mock implements VoiceService {}

const _phone = Size(390, 844);
const _tablet = Size(1200, 900);

const _googleUser = AppUser(
  uid: 'u1',
  email: 'priya@example.com',
  displayName: 'Priya Sharma',
);

void main() {
  late _MockAuthCubit auth;
  late _MockThemeCubit theme;
  late _MockLanguageCubit language;
  late SettingsRepository settings;

  setUpAll(() => registerFallbackValue(ThemeMode.system));

  setUp(() async {
    // Real settings over in-memory prefs, so tiles show what was saved.
    SharedPreferences.setMockInitialValues({});
    settings = SettingsRepository(await SharedPreferences.getInstance());
    PackageInfo.setMockInitialValues(
      appName: 'PaisaPilot',
      packageName: 'com.example.paisa_pilot',
      version: '1.2.0',
      buildNumber: '7',
      buildSignature: '',
    );
    auth = _MockAuthCubit();
    theme = _MockThemeCubit();
    language = _MockLanguageCubit();
    when(() => auth.state).thenReturn(const AuthAuthenticated(_googleUser));
    when(() => auth.signOut()).thenAnswer((_) async {});
    when(() => theme.state).thenReturn(ThemeMode.light);
    when(() => theme.setThemeMode(any())).thenAnswer((_) async {});
    when(() => language.state).thenReturn('en');
    when(() => language.setLanguage(any())).thenAnswer((_) async {});
  });

  Future<void> pumpSettings(
    WidgetTester tester, {
    Size size = _phone,
    Brightness brightness = Brightness.light,
    VoiceService? voice,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        theme: ThemeData(brightness: brightness),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<AuthCubit>.value(value: auth),
            BlocProvider<ThemeCubit>.value(value: theme),
            BlocProvider<LanguageCubit>.value(value: language),
          ],
          child: SettingsScreen(settings: settings, voice: voice),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Scrolls [finder] into view, then taps it.
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  for (final (name, size) in [('phone', _phone), ('tablet', _tablet)]) {
    for (final brightness in Brightness.values) {
      testWidgets('shows every section on a $name (${brightness.name})', (
        tester,
      ) async {
        await pumpSettings(tester, size: size, brightness: brightness);

        expect(find.text('Priya Sharma'), findsOneWidget);
        expect(find.text('priya@example.com'), findsOneWidget);
        expect(find.text(Strings.settingsSignedInGoogle), findsOneWidget);
        for (final title in [
          Strings.settingsLanguage,
          Strings.settingsAppearance,
          Strings.settingsMoney,
          Strings.settingsVoice,
          Strings.settingsPrivacy,
          Strings.settingsAbout,
        ]) {
          expect(find.text(title), findsOneWidget);
        }
        expect(find.text(Strings.settingsBudgetNotSet), findsOneWidget);
        expect(
          find.text(Strings.settingsVersion('1.2.0', '7')),
          findsOneWidget,
        );
        expect(find.text(Strings.signOut), findsOneWidget);
        // No speech engine registered: no button that can't work.
        expect(find.text(Strings.settingsTestVoice), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('an email account says so', (tester) async {
    when(() => auth.state).thenReturn(
      const AuthAuthenticated(AppUser(uid: 'u2', email: 'amit@example.com')),
    );
    await pumpSettings(tester);
    expect(find.text('amit'), findsOneWidget);
    expect(find.text(Strings.settingsSignedInEmail), findsOneWidget);
  });

  testWidgets('tapping a theme segment changes the theme', (tester) async {
    await pumpSettings(tester);
    await tapVisible(tester, find.text(Strings.settingsThemeDark));
    verify(() => theme.setThemeMode(ThemeMode.dark)).called(1);
  });

  testWidgets('the app language comes first and calls the cubit', (
    tester,
  ) async {
    await pumpSettings(tester);
    // Above Appearance, so it is easy to find for someone who can't read
    // the current language.
    expect(
      tester.getTopLeft(find.text(Strings.settingsAppLanguage)).dy,
      lessThan(tester.getTopLeft(find.text(Strings.settingsTheme)).dy),
    );
    expect(find.text(Strings.settingsAppLanguageHelp), findsOneWidget);
    await tapVisible(tester, find.text(Strings.languageHindi));
    verify(() => language.setLanguage('hi')).called(1);
  });

  testWidgets('budget tile opens the dialog and shows the saved budget', (
    tester,
  ) async {
    await pumpSettings(tester);
    await tapVisible(tester, find.text(Strings.budgetTitle));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(Strings.budgetHelp), findsOneWidget);

    await tester.enterText(find.byType(TextField), '20000');
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();

    expect(settings.monthlyBudget, 20000);
    expect(
      find.text(Strings.settingsBudgetPerMonth('₹20,000')),
      findsOneWidget,
    );
  });

  testWidgets('voice: Hindi by default, language and read-aloud are saved', (
    tester,
  ) async {
    final voice = _MockVoiceService();
    when(
      () => voice.speak(any(), locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    await pumpSettings(tester, voice: voice);

    await tapVisible(tester, find.text(Strings.settingsTestVoice));
    verify(
      () => voice.speak(
        Strings.settingsVoiceSampleHindi,
        locale: SettingsRepository.hindi,
      ),
    ).called(1);

    // "English" is also an app-language option: tap the voice one.
    await tapVisible(
      tester,
      find.descendant(
        of: find.byType(VoiceLanguageSelector),
        matching: find.text(Strings.settingsVoiceEnglish),
      ),
    );
    expect(settings.voiceLocale, SettingsRepository.english);
    await tapVisible(tester, find.text(Strings.settingsTestVoice));
    verify(
      () => voice.speak(
        Strings.settingsVoiceSampleEnglish,
        locale: SettingsRepository.english,
      ),
    ).called(1);

    await tapVisible(tester, find.byType(Switch));
    expect(settings.autoSpeakAnswers, isTrue);
  });

  testWidgets('sign out asks first, and Cancel keeps you signed in', (
    tester,
  ) async {
    await pumpSettings(tester);
    final inDialog = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(Strings.signOut),
    );

    await tapVisible(tester, find.text(Strings.signOut));
    expect(find.text(Strings.settingsSignOutQuestion), findsOneWidget);
    await tester.tap(find.text(Strings.cancel));
    await tester.pumpAndSettle();
    verifyNever(() => auth.signOut());

    await tapVisible(tester, find.text(Strings.signOut));
    await tester.tap(inDialog);
    await tester.pumpAndSettle();
    verify(() => auth.signOut()).called(1);
  });
}
