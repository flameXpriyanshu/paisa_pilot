import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/strings.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import 'button_spinner.dart';

/// "Continue with Google". Disabled while any sign-in is running; shows a
/// spinner only when it was this button that started it.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AuthCubit>().state;
    final busy = state is AuthLoading;
    final loading = state is AuthLoading && state.method == AuthMethod.google;

    return OutlinedButton.icon(
      onPressed: busy
          ? null
          : () => context.read<AuthCubit>().signInWithGoogle(),
      icon: loading
          ? const ButtonSpinner()
          : const Icon(Icons.g_mobiledata_rounded, size: 30),
      label: Text(Strings.continueWithGoogle),
    );
  }
}
