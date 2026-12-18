import 'package:flutter/material.dart';

/// Spacing tokens on a 4-point grid. 16 is the default screen margin.
abstract final class Gap {
  static const xs = 4.0;
  static const s = 8.0;
  static const sm = 12.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

/// Corner radii: 12 for inputs (UX doc), 16 for cards, 24 for the hero card
/// and bottom sheets, and a pill for chips and badges.
abstract final class Corners {
  static const input = 12.0;
  static const card = 16.0;
  static const hero = 24.0;
  static const sheet = 24.0;
  static const pill = 999.0;
}

/// Soft shadows. Flat Material 3 surfaces can look washed out on a phone;
/// one subtle shadow gives cards depth without looking heavy.
abstract final class AppShadows {
  static List<BoxShadow> card(Brightness brightness) => [
    BoxShadow(
      color: Colors.black.withValues(
        alpha: brightness == Brightness.light ? 0.06 : 0.3,
      ),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> hero(Color tint) => [
    BoxShadow(
      color: tint.withValues(alpha: 0.35),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];
}

/// Standard animation timings, so every screen moves the same way.
abstract final class Motion {
  static const fast = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);
  static const curve = Curves.easeOutCubic;
}
