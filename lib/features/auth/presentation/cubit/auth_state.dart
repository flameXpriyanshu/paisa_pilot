import 'package:equatable/equatable.dart';

import '../../data/auth_repository.dart';

/// Which button the user tapped, so only that one shows a spinner.
enum AuthMethod { google, email }

/// Sealed: a switch over AuthState must handle every case, and the compiler
/// checks it. Equatable lets bloc skip emitting a state equal to the last.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// App just started; Firebase hasn't said who is signed in yet.
class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading(this.method);

  final AuthMethod method;

  @override
  List<Object?> get props => [method];
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);

  final AppUser user;

  @override
  List<Object?> get props => [user];
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({this.message});

  /// Shown on the sign-in screen, e.g. "Please sign in again."
  final String? message;

  @override
  List<Object?> get props => [message];
}

class AuthFailure extends AuthState {
  const AuthFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
