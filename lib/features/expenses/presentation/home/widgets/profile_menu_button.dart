import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/router/routes.dart';
import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/gradient_card.dart';

/// A round avatar with the user's initial that opens Profile & Settings.
/// Sign out lives there now, behind a confirm dialog, instead of in a
/// one-item menu where it was easy to hit by accident.
class ProfileMenuButton extends StatelessWidget {
  const ProfileMenuButton({super.key, required this.name});

  /// First name; the avatar shows its first letter, or a person icon.
  final String name;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: Strings.settingsOpen,
      child: Material(
        type: MaterialType.transparency,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          // push (not go): Settings opens above the tabs and Back returns
          // to Home.
          onTap: () => context.push(Routes.settings),
          // A button to screen readers; the tooltip gives its name, so the
          // lone initial letter isn't read out.
          child: Semantics(
            button: true,
            excludeSemantics: true,
            child: _Avatar(name: name),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final initial = name.isEmpty ? null : name.characters.first.toUpperCase();
    return Ink(
      width: 44,
      height: 44,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.brandGradient,
      ),
      // Same gradient as the hero card, so the same on-gradient colour.
      child: Center(
        child: initial == null
            ? const Icon(Icons.person_rounded, color: GradientCard.foreground)
            : Text(
                initial,
                style: context.text.titleMedium?.copyWith(
                  color: GradientCard.foreground,
                ),
              ),
      ),
    );
  }
}
