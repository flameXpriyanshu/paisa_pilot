import 'package:flutter/material.dart';

import '../strings.dart';

/// The 8 fixed categories. [label] is the English value the API uses;
/// [displayName] is what the screen shows, in the app language.
///
/// Named `ExpenseCategory` (not `Category`) because Flutter's foundation
/// library already exports a `Category` annotation.
enum ExpenseCategory {
  food('Food', Icons.restaurant_outlined),
  groceries('Groceries', Icons.local_grocery_store_outlined),
  transport('Transport', Icons.directions_car_outlined),
  shopping('Shopping', Icons.shopping_bag_outlined),
  bills('Bills', Icons.receipt_outlined),
  entertainment('Entertainment', Icons.movie_outlined),
  health('Health', Icons.favorite_outline),
  other('Other', Icons.category_outlined);

  const ExpenseCategory(this.label, this.icon);

  final String label;
  final IconData icon;

  /// The name on screen, e.g. "Food" or "खाना".
  String get displayName => switch (this) {
    food => Strings.categoryFood,
    groceries => Strings.categoryGroceries,
    transport => Strings.categoryTransport,
    shopping => Strings.categoryShopping,
    bills => Strings.categoryBills,
    entertainment => Strings.categoryEntertainment,
    health => Strings.categoryHealth,
    other => Strings.categoryOther,
  };

  /// Parses the API value; returns null for unknown or missing values.
  static ExpenseCategory? fromApi(String? value) {
    for (final category in values) {
      if (category.label == value) return category;
    }
    return null;
  }
}
