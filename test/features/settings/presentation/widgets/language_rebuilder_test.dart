import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:paisa_pilot/features/auth/presentation/cubit/auth_state.dart';
import 'package:paisa_pilot/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:paisa_pilot/features/settings/data/settings_repository.dart';
import 'package:paisa_pilot/features/settings/presentation/cubit/language_cubit.dart';
import 'package:paisa_pilot/features/settings/presentation/widgets/language_rebuilder.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthCubit extends MockCubit<AuthState> implements AuthCubit {}

void main() {
  late LanguageCubit language;
  late _MockAuthCubit auth;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    language = LanguageCubit(
      SettingsRepository(await SharedPreferences.getInstance()),
    );
    auth = _MockAuthCubit();
    when(() => auth.state).thenReturn(const AuthUnauthenticated());
  });

  tearDown(() async {
    await language.close();
    Strings.language = 'en';
  });

  testWidgets('switching the language updates every screen in place', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // The same wiring as PaisaPilotApp, with a plain theme (no font
    // downloads in tests).
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<LanguageCubit>.value(value: language),
          BlocProvider<AuthCubit>.value(value: auth),
        ],
        child: LanguageRebuilder(
          builder: (context, locale) => MaterialApp(
            locale: locale,
            supportedLocales: const [Locale('en'), Locale('hi')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SignInScreen(),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // Some state to keep: a pushed page, typed text and a toggled form.
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'priya@example.com',
    );
    await tester.ensureVisible(find.text(Strings.needAccount));
    await tester.tap(find.text(Strings.needAccount));
    await tester.pumpAndSettle();
    expect(find.text('Create account'), findsOneWidget);

    await language.setLanguage('hi');
    await tester.pumpAndSettle();

    // Our strings (including ones inside const widgets) are Hindi now...
    expect(find.text('Create account'), findsNothing);
    expect(find.text('अकाउंट बनाएँ'), findsOneWidget);
    expect(
      find.text('सेकंडों में खर्च लिखें। पूछें कि पैसा कहाँ गया।'),
      findsOneWidget,
    );
    // ...and so are Flutter's own.
    final context = tester.element(find.byType(SignInScreen));
    expect(MaterialLocalizations.of(context).cancelButtonLabel, 'रद्द करें');
    // Nothing was reset: same page, same typed text, same form mode.
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('priya@example.com'), findsOneWidget);

    await language.setLanguage('en');
    await tester.pumpAndSettle();
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('priya@example.com'), findsOneWidget);
  });
}
