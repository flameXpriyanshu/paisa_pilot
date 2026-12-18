import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/auth/data/auth_repository.dart';
import 'package:paisa_pilot/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:paisa_pilot/features/auth/presentation/cubit/auth_state.dart';

import '../../../../helpers/fixtures.dart';

void main() {
  late MockAuthRepository repository;
  late StreamController<AppUser?> users;
  const priya = AppUser(uid: 'u1', displayName: 'Priya Sharma');

  setUp(() {
    repository = MockAuthRepository();
    users = StreamController<AppUser?>.broadcast();
    when(() => repository.authStateChanges()).thenAnswer((_) => users.stream);
  });

  tearDown(() => users.close());

  test('AppUser.firstName uses the display name, then the email', () {
    expect(priya.firstName, 'Priya');
    expect(const AppUser(uid: 'u', email: 'pk@example.com').firstName, 'pk');
  });

  blocTest<AuthCubit, AuthState>(
    'follows Firebase: user → authenticated, null → unauthenticated',
    build: () => AuthCubit(repository),
    act: (_) async {
      users.add(priya);
      await Future<void>.delayed(Duration.zero);
      users.add(null);
    },
    expect: () => [const AuthAuthenticated(priya), const AuthUnauthenticated()],
  );

  blocTest<AuthCubit, AuthState>(
    'closing the Google picker is not an error',
    setUp: () => when(
      () => repository.signInWithGoogle(),
    ).thenThrow(const AuthCancelledException()),
    build: () => AuthCubit(repository),
    act: (cubit) => cubit.signInWithGoogle(),
    expect: () => [
      const AuthLoading(AuthMethod.google),
      const AuthUnauthenticated(),
    ],
  );

  blocTest<AuthCubit, AuthState>(
    'a failed sign-in shows the doc message',
    setUp: () => when(
      () => repository.signInWithEmail(any(), any()),
    ).thenThrow(Exception('wrong password')),
    build: () => AuthCubit(repository),
    act: (cubit) => cubit.signInWithEmail(
      email: 'pk@example.com',
      password: 'secret1',
      createAccount: false,
    ),
    expect: () => [
      const AuthLoading(AuthMethod.email),
      AuthFailure(Strings.signInError),
    ],
  );

  blocTest<AuthCubit, AuthState>(
    'an expired session signs out with "Please sign in again."',
    setUp: () => when(() => repository.signOut()).thenAnswer((_) async {
      users.add(null);
    }),
    build: () => AuthCubit(repository),
    seed: () => const AuthAuthenticated(priya),
    act: (cubit) => cubit.sessionExpired(),
    expect: () => [AuthUnauthenticated(message: Strings.sessionExpired)],
  );
}
