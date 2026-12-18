import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../../auth/presentation/cubit/auth_state.dart';
import 'profile_menu_button.dart';
import 'voice_command_button.dart';

/// "Hi, Priya" with a short subtitle, then the voice assistant's mic and
/// the profile menu on the right.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    final firstName = auth is AuthAuthenticated ? auth.user.firstName : '';

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                Strings.greeting(firstName),
                style: context.text.headlineSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                Strings.homeSubtitle,
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: Gap.sm),
        // Talk to the app: add, find, ask or change a setting by voice.
        const VoiceCommandButton(),
        const SizedBox(width: Gap.sm),
        ProfileMenuButton(name: firstName),
      ],
    );
  }
}
