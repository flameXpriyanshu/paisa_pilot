import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/gradient_card.dart';
import '../../../../core/widgets/app_mark.dart';

/// Shown for a moment at launch while Firebase restores the session:
/// the brand mark centred on the brand gradient.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const onGradient = GradientCard.foreground;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppColors.brandGradient),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppMark(size: 96),
                const SizedBox(height: Gap.l),
                Text(
                  Strings.appName,
                  style: context.text.headlineMedium?.copyWith(
                    color: onGradient,
                  ),
                ),
                const SizedBox(height: Gap.xl),
                const SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: onGradient,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
