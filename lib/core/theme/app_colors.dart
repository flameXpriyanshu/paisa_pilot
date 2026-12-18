import 'package:flutter/material.dart';

import '../models/expense_category.dart';

/// Colour tokens. The four named colours come from the UX doc's "Visual
/// design basics" table; everything else is derived from them.
abstract final class AppColors {
  /// Seed / primary: buttons, active tab, hero card.
  static const seed = Color(0xFF0F766E);

  /// Spend down vs last month.
  static const success = Color(0xFF16A34A);

  /// Low-confidence AI fields.
  static const warning = Color(0xFFD97706);

  /// Spend up, errors.
  static const error = Color(0xFFDC2626);

  /// The hero card and sign-in header: deep teal into a brighter teal.
  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B5F58), Color(0xFF0F766E), Color(0xFF14B8A6)],
    stops: [0, 0.55, 1],
  );

  /// Accent for AI features (Ask tab, "filled by AI" badges).
  static const aiGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F766E), Color(0xFF6366F1)],
  );

  /// Slightly tinted page backgrounds so white cards stand out.
  static const lightBackground = Color(0xFFF4F7F6);
  static const darkBackground = Color(0xFF0B1211);
}

/// One colour per category, used for icon badges and the category bars.
/// Chosen to stay readable on both light and dark backgrounds.
extension CategoryColors on ExpenseCategory {
  Color get color => switch (this) {
    ExpenseCategory.food => const Color(0xFFF97316),
    ExpenseCategory.groceries => const Color(0xFF22C55E),
    ExpenseCategory.transport => const Color(0xFF3B82F6),
    ExpenseCategory.shopping => const Color(0xFFEC4899),
    ExpenseCategory.bills => const Color(0xFFEAB308),
    ExpenseCategory.entertainment => const Color(0xFF8B5CF6),
    ExpenseCategory.health => const Color(0xFFEF4444),
    ExpenseCategory.other => const Color(0xFF64748B),
  };
}
