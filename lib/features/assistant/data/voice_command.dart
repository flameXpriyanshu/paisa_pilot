import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show ThemeMode;

import '../../../core/models/expense_category.dart';

/// What a voice or typed command asks the app to do (docs/API.md,
/// `POST /command`). [api] is the value the server sends.
enum VoiceAction {
  addExpense('add_expense'),
  openAdd('open_add'),
  showTransactions('show_transactions'),
  ask('ask'),
  openHome('open_home'),
  openSettings('open_settings'),
  setTheme('set_theme'),
  setLanguage('set_language'),
  setBudget('set_budget'),
  unknown('unknown');

  const VoiceAction(this.api);

  final String api;

  static VoiceAction fromApi(Object? value) =>
      values.firstWhere((action) => action.api == value, orElse: () => unknown);
}

/// One understood command: the [action] plus the few fields it needs.
/// [text] is what the user said or typed; `add_expense` sends it on to
/// `/extract` and `ask` to the chat.
class VoiceCommand extends Equatable {
  const VoiceCommand(
    this.action, {
    required this.text,
    this.category,
    this.search,
    this.theme,
    this.language,
    this.budget,
  });

  /// Largest budget the app accepts: ₹1 crore (as the budget dialog).
  static const maxBudget = 10000000.0;

  /// The server's `search` is a merchant or a word, never a sentence.
  static const maxSearchLength = 60;

  final VoiceAction action;
  final String text;
  final ExpenseCategory? category;
  final String? search;

  /// Only light or dark: the app has no "system" theme.
  final ThemeMode? theme;

  /// "en" or "hi".
  final String? language;

  /// Rupees, or null to open the budget dialog.
  final double? budget;

  /// Parses the server's answer defensively: a field outside the contract
  /// is dropped, and an action that can't work without its field (a theme
  /// that isn't light/dark, a language that isn't en/hi) becomes `unknown`,
  /// so the app's own rules get a go instead.
  factory VoiceCommand.fromJson(
    Map<String, dynamic> json, {
    required String text,
  }) {
    final action = VoiceAction.fromApi(json['action']);
    final theme = switch (json['theme']) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => null,
    };
    final language = switch (json['language']) {
      final String code when code == 'en' || code == 'hi' => code,
      _ => null,
    };
    final rawBudget = json['budget'];
    final budget = rawBudget is num && rawBudget >= 1 && rawBudget <= maxBudget
        ? rawBudget.toDouble()
        : null;
    final rawSearch = json['search'];
    final search = rawSearch is String ? rawSearch.trim() : '';

    if ((action == VoiceAction.setTheme && theme == null) ||
        (action == VoiceAction.setLanguage && language == null)) {
      return VoiceCommand(VoiceAction.unknown, text: text);
    }
    return VoiceCommand(
      action,
      text: text,
      category: action == VoiceAction.showTransactions
          ? ExpenseCategory.fromApi(json['category'] as String?)
          : null,
      search:
          action == VoiceAction.showTransactions &&
              search.isNotEmpty &&
              search.length <= maxSearchLength
          ? search
          : null,
      theme: action == VoiceAction.setTheme ? theme : null,
      language: action == VoiceAction.setLanguage ? language : null,
      budget: action == VoiceAction.setBudget ? budget : null,
    );
  }

  @override
  List<Object?> get props => [
    action,
    text,
    category,
    search,
    theme,
    language,
    budget,
  ];
}
