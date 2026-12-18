import 'package:flutter/material.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import 'auth_message.dart';
import 'email_sign_in_form.dart';
import 'google_sign_in_button.dart';
import 'or_divider.dart';

/// The white card on the sign-in page: welcome text, the email form,
/// "or", the Google button, and any error.
class SignInCard extends StatelessWidget {
  const SignInCard({super.key});

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return AppCard(
      padding: const EdgeInsets.all(Gap.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(Strings.signInWelcome, style: text.headlineSmall),
          const SizedBox(height: Gap.xs),
          Text(
            Strings.signInCardSubtitle,
            style: text.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Gap.l),
          const EmailSignInForm(),
          const SizedBox(height: Gap.s),
          const OrDivider(),
          const SizedBox(height: Gap.m),
          const GoogleSignInButton(),
          const AuthMessage(),
        ],
      ),
    );
  }
}
