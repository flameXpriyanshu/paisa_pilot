import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/features/assistant/data/voice_command.dart';

Map<String, dynamic> _json(String action, [Map<String, dynamic>? fields]) => {
  'action': action,
  'category': null,
  'search': null,
  'theme': null,
  'language': null,
  'budget': null,
  ...?fields,
};

void main() {
  VoiceCommand parse(Map<String, dynamic> json) =>
      VoiceCommand.fromJson(json, text: 'said');

  test('parses show_transactions with category and search', () {
    final command = parse(
      _json('show_transactions', {'category': 'Food', 'search': ' Swiggy '}),
    );
    expect(command.action, VoiceAction.showTransactions);
    expect(command.category, ExpenseCategory.food);
    expect(command.search, 'Swiggy');
    expect(command.text, 'said');
  });

  test('parses theme, language and budget', () {
    expect(parse(_json('set_theme', {'theme': 'dark'})).theme, ThemeMode.dark);
    expect(parse(_json('set_language', {'language': 'hi'})).language, 'hi');
    expect(parse(_json('set_budget', {'budget': 15000})).budget, 15000);
    expect(parse(_json('set_budget')).budget, isNull);
  });

  test('every action name maps', () {
    for (final action in VoiceAction.values) {
      expect(VoiceAction.fromApi(action.api), action);
    }
    expect(VoiceAction.fromApi('fly_to_moon'), VoiceAction.unknown);
    expect(VoiceAction.fromApi(null), VoiceAction.unknown);
  });

  test('a theme or language outside the contract becomes unknown', () {
    // "system" is no longer a theme the app offers.
    expect(
      parse(_json('set_theme', {'theme': 'system'})).action,
      VoiceAction.unknown,
    );
    expect(
      parse(_json('set_language', {'language': 'fr'})).action,
      VoiceAction.unknown,
    );
  });

  test('drops fields that do not belong to the action or are out of range', () {
    final ask = parse(_json('ask', {'category': 'Food', 'theme': 'dark'}));
    expect(ask.category, isNull);
    expect(ask.theme, isNull);
    expect(parse(_json('set_budget', {'budget': 999999999})).budget, isNull);
    expect(
      parse(_json('show_transactions', {'category': 'Pets'})).category,
      isNull,
    );
    expect(
      parse(_json('show_transactions', {'search': 'x' * 100})).search,
      isNull,
    );
  });
}
