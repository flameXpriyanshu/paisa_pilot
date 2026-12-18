import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/router/app_router.dart';
import 'package:paisa_pilot/core/router/routes.dart';
import 'package:paisa_pilot/features/auth/data/auth_repository.dart';
import 'package:paisa_pilot/features/auth/presentation/cubit/auth_state.dart';

void main() {
  const user = AuthAuthenticated(AppUser(uid: 'u1'));

  test('waits on the splash screen until Firebase answers', () {
    expect(authRedirect(const AuthInitial(), Routes.home), Routes.splash);
    expect(authRedirect(const AuthInitial(), Routes.splash), isNull);
  });

  test('signed-out users go to sign in', () {
    expect(
      authRedirect(const AuthUnauthenticated(), Routes.home),
      Routes.signIn,
    );
    expect(authRedirect(const AuthUnauthenticated(), Routes.signIn), isNull);
    expect(authRedirect(const AuthFailure('x'), Routes.signIn), isNull);
  });

  test('signed-in users skip sign in and splash', () {
    expect(authRedirect(user, Routes.signIn), Routes.home);
    expect(authRedirect(user, Routes.splash), Routes.home);
    expect(authRedirect(user, Routes.ask), isNull);
  });

  test('settings is only for signed-in users', () {
    expect(authRedirect(user, Routes.settings), isNull);
    expect(
      authRedirect(const AuthUnauthenticated(), Routes.settings),
      Routes.signIn,
    );
  });
}
