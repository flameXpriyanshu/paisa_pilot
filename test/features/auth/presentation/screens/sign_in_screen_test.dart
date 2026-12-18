import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:paisa_pilot/features/auth/presentation/cubit/auth_state.dart';
import 'package:paisa_pilot/features/auth/presentation/screens/sign_in_screen.dart';

class MockAuthCubit extends MockCubit<AuthState> implements AuthCubit {}

void main() {
  late MockAuthCubit auth;

  setUp(() {
    auth = MockAuthCubit();
    when(() => auth.state).thenReturn(const AuthUnauthenticated());
  });

  Future<void> pumpSignIn(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<AuthCubit>.value(
          value: auth,
          child: const SignInScreen(),
        ),
      ),
    );
  }

  for (final (name, size) in [
    ('phone', const Size(390, 844)),
    ('tablet', const Size(1024, 768)),
  ]) {
    testWidgets('shows the pitch, form and Google button on a $name', (
      tester,
    ) async {
      await pumpSignIn(tester, size);
      expect(find.text(Strings.appName), findsOneWidget);
      expect(find.text(Strings.signInPitch), findsOneWidget);
      expect(find.text(Strings.continueWithGoogle), findsOneWidget);
      expect(find.text(Strings.email), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('checks the form before signing in', (tester) async {
    await pumpSignIn(tester, const Size(390, 844));
    await tester.tap(find.text(Strings.signIn));
    await tester.pump();
    expect(find.text(Strings.emailInvalid), findsOneWidget);
    expect(find.text(Strings.passwordTooShort), findsOneWidget);
    verifyNever(
      () => auth.signInWithEmail(
        email: any(named: 'email'),
        password: any(named: 'password'),
        createAccount: any(named: 'createAccount'),
      ),
    );
  });

  testWidgets('Google button calls the cubit', (tester) async {
    when(() => auth.signInWithGoogle()).thenAnswer((_) async {});
    await pumpSignIn(tester, const Size(390, 844));
    await tester.ensureVisible(find.text(Strings.continueWithGoogle));
    await tester.tap(find.text(Strings.continueWithGoogle));
    verify(() => auth.signInWithGoogle()).called(1);
  });

  testWidgets('shows a sign-in error', (tester) async {
    when(() => auth.state).thenReturn(AuthFailure(Strings.signInError));
    await pumpSignIn(tester, const Size(390, 844));
    expect(find.text(Strings.signInError), findsOneWidget);
  });
}
