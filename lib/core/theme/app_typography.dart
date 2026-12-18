import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Two fonts: Plus Jakarta Sans for headings and amounts (friendly, bold
/// numbers that catch the eye), Inter for body text (very readable at small
/// sizes). Sizes follow the UX doc: 32 hero amount, 20 titles, 16 body,
/// 12 labels.
///
/// Neither font has Devanagari. Hindi text needs no extra font: Flutter
/// draws any missing glyph with the phone's own fallback font (every
/// Android phone ships Noto Sans Devanagari), and MaterialApp's `hi`
/// locale steers that fallback to the Hindi one. No download, no boxes.
abstract final class AppTypography {
  static TextTheme textTheme(ColorScheme scheme) {
    final base = GoogleFonts.interTextTheme();
    TextStyle heading(double size, FontWeight weight, {double? spacing}) =>
        GoogleFonts.plusJakartaSans(
          fontSize: size,
          fontWeight: weight,
          letterSpacing: spacing,
          color: scheme.onSurface,
        );
    TextStyle body(double size, {FontWeight? weight, Color? color}) =>
        GoogleFonts.inter(
          fontSize: size,
          fontWeight: weight,
          color: color ?? scheme.onSurface,
        );

    return base.copyWith(
      displaySmall: heading(36, FontWeight.w800, spacing: -1),
      headlineLarge: heading(32, FontWeight.w800, spacing: -0.8),
      headlineMedium: heading(26, FontWeight.w700, spacing: -0.5),
      headlineSmall: heading(22, FontWeight.w700, spacing: -0.3),
      titleLarge: heading(20, FontWeight.w700, spacing: -0.2),
      titleMedium: heading(16, FontWeight.w700),
      titleSmall: heading(14, FontWeight.w600),
      bodyLarge: body(16),
      bodyMedium: body(14),
      bodySmall: body(12, color: scheme.onSurfaceVariant),
      labelLarge: body(14, weight: FontWeight.w600),
      labelMedium: body(
        12,
        weight: FontWeight.w500,
        color: scheme.onSurfaceVariant,
      ),
      labelSmall: body(
        11,
        weight: FontWeight.w500,
        color: scheme.onSurfaceVariant,
      ),
    );
  }

  /// Amounts line up in columns when every digit has the same width.
  static const tabularFigures = [FontFeature.tabularFigures()];
}

/// Shortcuts so widgets write `context.text.titleLarge` and
/// `context.colors.primary` instead of the long `Theme.of(context)` form.
extension ThemeShortcuts on BuildContext {
  ThemeData get theme => Theme.of(this);
  TextTheme get text => Theme.of(this).textTheme;
  ColorScheme get colors => Theme.of(this).colorScheme;
}
