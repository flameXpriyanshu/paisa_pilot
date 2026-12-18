import 'package:flutter/material.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/gradient_card.dart';
import '../../../auth/data/auth_repository.dart';

/// True when [user] signed in with Google.
///
/// AppUser has no provider field, so this infers it: a Google account
/// always brings a display name, while email accounts created in this app
/// never get one.
bool signedInWithGoogle(AppUser user) =>
    user.displayName?.trim().isNotEmpty ?? false;

/// The top of Settings: who is signed in, on the brand gradient so the
/// screen opens with the same hero look as Home.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final name = user.displayName?.trim();
    final email = user.email;
    final google = signedInWithGoogle(user);
    final first = user.firstName;
    const onGradient = GradientCard.foreground;
    return GradientCard(
      child: Row(
        children: [
          _Avatar(
            initial: first.isEmpty ? '?' : first.characters.first.toUpperCase(),
          ),
          const SizedBox(width: Gap.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (name == null || name.isEmpty) ? user.firstName : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleLarge?.copyWith(color: onGradient),
                ),
                if (email != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodyMedium?.copyWith(
                      color: onGradient.withValues(alpha: 0.85),
                    ),
                  ),
                ],
                const SizedBox(height: Gap.s),
                _ProviderPill(
                  icon: google
                      ? Icons.account_circle_outlined
                      : Icons.mail_outline_rounded,
                  label: google
                      ? Strings.settingsSignedInGoogle
                      : Strings.settingsSignedInEmail,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A large frosted circle with the user's initial (Home shows a small one).
class _Avatar extends StatelessWidget {
  const _Avatar({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    const onGradient = GradientCard.foreground;
    return Container(
      width: 64,
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: onGradient.withValues(alpha: 0.18),
        border: Border.all(color: onGradient.withValues(alpha: 0.4), width: 2),
      ),
      child: Text(
        initial,
        style: context.text.headlineSmall?.copyWith(color: onGradient),
      ),
    );
  }
}

/// "Signed in with Google" as a small frosted pill.
class _ProviderPill extends StatelessWidget {
  const _ProviderPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    const onGradient = GradientCard.foreground;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.s, vertical: 3),
      decoration: BoxDecoration(
        color: onGradient.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(Corners.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: onGradient),
          const SizedBox(width: Gap.xs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelMedium?.copyWith(color: onGradient),
            ),
          ),
        ],
      ),
    );
  }
}
