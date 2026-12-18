import 'package:flutter/material.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/gradient_card.dart';
import '../../../../core/widgets/app_mark.dart';

/// App mark, app name and the one-line pitch, in white on the gradient.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    const onGradient = GradientCard.foreground;
    final text = context.text;
    return Column(
      children: [
        const AppMark(),
        const SizedBox(height: Gap.m),
        Text(
          Strings.appName,
          textAlign: TextAlign.center,
          style: text.headlineLarge?.copyWith(color: onGradient),
        ),
        const SizedBox(height: Gap.s),
        Text(
          Strings.signInPitch,
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(
            color: onGradient.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }
}
