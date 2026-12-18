import 'package:flutter/material.dart';

import 'gradient_card.dart';

/// The app's mark (the same ₹ and sparkle as the launcher icon and the
/// launch screen) in a frosted rounded square. Meant to sit on the brand
/// gradient (sign-in header, splash).
class AppMark extends StatelessWidget {
  const AppMark({super.key, this.size = 72});

  /// Original artwork drawn by tool/make_brand_assets.py.
  static const asset = 'assets/branding/splash_logo.png';

  final double size;

  @override
  Widget build(BuildContext context) {
    const onGradient = GradientCard.foreground;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        // Frosted white so the gradient shows through: lighter than a
        // solid tile, and it works on any shade of the gradient.
        color: onGradient.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: onGradient.withValues(alpha: 0.35)),
      ),
      child: Image.asset(
        asset,
        width: size * 0.9,
        height: size * 0.9,
        // Screen readers: the app name is always shown next to the mark.
        excludeFromSemantics: true,
        // If the image ever failed to load, fall back to a plain rupee.
        errorBuilder: (_, _, _) => Icon(
          Icons.currency_rupee_rounded,
          size: size * 0.55,
          color: onGradient,
        ),
      ),
    );
  }
}
