import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';

/// Sign out, in the error colour and behind a confirm dialog: it is the one
/// action on this screen that is annoying to undo by accident.
///
/// No navigation here: signing out changes AuthCubit's state and the
/// router's redirect takes the user to Sign in.
class SignOutButton extends StatelessWidget {
  const SignOutButton({super.key});

  Future<void> _confirmAndSignOut(BuildContext context) async {
    final auth = context.read<AuthCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.logout_rounded),
        title: Text(Strings.settingsSignOutQuestion),
        content: Text(Strings.settingsSignOutHelp),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(Strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(88, 44),
              backgroundColor: dialogContext.colors.error,
              foregroundColor: dialogContext.colors.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(Strings.signOut),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final error = context.colors.error;
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: error,
        side: BorderSide(color: error.withValues(alpha: 0.5)),
      ),
      onPressed: () => _confirmAndSignOut(context),
      icon: const Icon(Icons.logout_rounded),
      label: Text(Strings.signOut),
    );
  }
}
