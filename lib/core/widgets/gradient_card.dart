import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The hero card: brand gradient, large corners, a coloured glow and two
/// faint circles for depth. Text and icons inside default to [foreground].
class GradientCard extends StatelessWidget {
  const GradientCard({
    super.key,
    required this.child,
    this.gradient = AppColors.brandGradient,
    this.padding = const EdgeInsets.all(Gap.l),
  });

  /// The gradient is the same deep teal in light and dark mode, so white
  /// content always has enough contrast on it.
  static const foreground = Colors.white;

  final Widget child;
  final LinearGradient gradient;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(Corners.hero);
    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: radius,
        boxShadow: AppShadows.hero(gradient.colors.first),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            const Positioned(top: -60, right: -40, child: _Circle(180)),
            const Positioned(bottom: -70, right: 60, child: _Circle(140)),
            Padding(
              padding: padding,
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: foreground),
                child: IconTheme.merge(
                  data: const IconThemeData(color: foreground),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A faint decorative circle that hints at light falling on the card.
class _Circle extends StatelessWidget {
  const _Circle(this.size);

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: GradientCard.foreground.withValues(alpha: 0.08),
    ),
  );
}
