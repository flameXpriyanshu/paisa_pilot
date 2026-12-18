import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/strings.dart';
import '../../data/auth_repository.dart';
import 'auth_state.dart';

/// Owns "who is signed in". A Cubit fits because the user's taps (sign in,
/// sign out) are plain method calls.
///
/// Firebase's auth stream is the single source of truth: sign-in methods
/// only start the flow, and the stream listener emits [AuthAuthenticated] or
/// [AuthUnauthenticated]. go_router listens to this cubit to redirect.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthInitial()) {
    _subscription = _repository.authStateChanges().listen(_onUserChanged);
  }

  final AuthRepository _repository;
  late final StreamSubscription<AppUser?> _subscription;

  /// Set before a forced sign-out so the sign-in screen can say why.
  String? _signOutMessage;

  void _onUserChanged(AppUser? user) {
    if (user != null) {
      emit(AuthAuthenticated(user));
    } else {
      emit(AuthUnauthenticated(message: _signOutMessage));
      _signOutMessage = null;
    }
  }

  Future<void> signInWithGoogle() async {
    emit(const AuthLoading(AuthMethod.google));
    try {
      await _repository.signInWithGoogle();
    } on AuthCancelledException {
      emit(const AuthUnauthenticated());
    } catch (_) {
      emit(AuthFailure(Strings.signInError));
    }
  }

  /// Signs in, or creates the account first when [createAccount] is true.
  Future<void> signInWithEmail({
    required String email,
    required String password,
    required bool createAccount,
  }) async {
    emit(const AuthLoading(AuthMethod.email));
    try {
      if (createAccount) {
        await _repository.createAccount(email.trim(), password);
      } else {
        await _repository.signInWithEmail(email.trim(), password);
      }
    } catch (_) {
      emit(AuthFailure(Strings.signInError));
    }
  }

  Future<void> signOut() => _repository.signOut();

  /// Called by the network layer when the token can't be refreshed.
  Future<void> sessionExpired() async {
    if (state is! AuthAuthenticated) return;
    _signOutMessage = Strings.sessionExpired;
    await _repository.signOut();
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
