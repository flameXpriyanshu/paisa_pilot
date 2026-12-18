import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/features/assistant/data/voice_command.dart';
import 'package:paisa_pilot/features/assistant/domain/command_rules.dart';

void main() {
  group('quick', () {
    final cases = <String, VoiceAction>{
      'dark mode': VoiceAction.setTheme,
      'डार्क मोड': VoiceAction.setTheme,
      'Light theme please': VoiceAction.setTheme,
      'लाइट मोड करो': VoiceAction.setTheme,
      'settings': VoiceAction.openSettings,
      'सेटिंग्स खोलो': VoiceAction.openSettings,
      'होम': VoiceAction.openHome,
      'go home': VoiceAction.openHome,
      'transactions': VoiceAction.showTransactions,
      'Show my transactions': VoiceAction.showTransactions,
      'लेन-देन': VoiceAction.showTransactions,
      'ट्रांजैक्शन दिखाओ': VoiceAction.showTransactions,
      'ट्रांजेक्शन': VoiceAction.showTransactions,
      'हिस्ट्री': VoiceAction.showTransactions,
      'switch to Hindi': VoiceAction.setLanguage,
      'हिंदी में करो': VoiceAction.setLanguage,
      'अंग्रेज़ी में करो': VoiceAction.setLanguage,
      'इंग्लिश': VoiceAction.setLanguage,
      'बजट': VoiceAction.setBudget,
      'add expense': VoiceAction.openAdd,
    };
    cases.forEach((text, action) {
      test('"$text" → ${action.api}', () {
        expect(CommandRules.quick(text)?.action, action);
      });
    });

    test('fills the theme and language', () {
      expect(CommandRules.quick('डार्क मोड')!.theme, ThemeMode.dark);
      expect(CommandRules.quick('लाइट')!.theme, ThemeMode.light);
      expect(CommandRules.quick('switch to Hindi')!.language, 'hi');
      // Nukta and no nukta are the same word.
      expect(CommandRules.quick('अंग्रेजी')!.language, 'en');
      expect(CommandRules.quick('अंग्रेज़ी में करो')!.language, 'en');
    });

    test('leaves longer commands to the server', () {
      expect(CommandRules.quick('show swiggy transactions'), isNull);
      expect(CommandRules.quick('खाने के लेन-देन दिखाओ'), isNull);
      expect(CommandRules.quick('200 रुपये दाल और तेल'), isNull);
      expect(CommandRules.quick(''), isNull);
    });
  });

  group('fallback', () {
    VoiceCommand fallback(String text) => CommandRules.fallback(text);

    test('an amount without a question adds an expense', () {
      expect(fallback('200 रुपये दाल और तेल').action, VoiceAction.addExpense);
      expect(fallback('kal swiggy pe 450').action, VoiceAction.addExpense);
      expect(fallback('₹99 chai').action, VoiceAction.addExpense);
      expect(fallback('दो सौ रुपये का पेट्रोल').action, VoiceAction.addExpense);
      expect(fallback('पाँच हज़ार किराया').action, VoiceAction.addExpense);
    });

    test('a question goes to Ask, even with a number in it', () {
      expect(fallback('इस महीने कितना खर्च हुआ?').action, VoiceAction.ask);
      expect(fallback('how much did I spend').action, VoiceAction.ask);
      expect(
        fallback('kya maine 5000 se zyada kharch kiya').action,
        VoiceAction.ask,
      );
      expect(fallback('सबसे बड़ा खर्च कौन सा था').action, VoiceAction.ask);
      expect(fallback('did I cross 2000 on food?').action, VoiceAction.ask);
    });

    test('add words without an amount open the add flow', () {
      expect(fallback('नया खर्च जोड़ना है').action, VoiceAction.openAdd);
      expect(fallback('add a payment').action, VoiceAction.openAdd);
      expect(fallback('ऐड करना है').action, VoiceAction.openAdd);
    });

    test('transactions with a category', () {
      final food = fallback('खाने के लेन-देन दिखाओ');
      expect(food.action, VoiceAction.showTransactions);
      expect(food.category, ExpenseCategory.food);
      expect(
        fallback('show my grocery history').category,
        ExpenseCategory.groceries,
      );
      expect(fallback('सारे ट्रांजेक्शन्स दिखाइए').category, isNull);
    });

    test('settings, theme, language and home inside longer sentences', () {
      expect(
        fallback('please open the settings page').action,
        VoiceAction.openSettings,
      );
      expect(fallback('ऐप को डार्क थीम में कर दो').theme, ThemeMode.dark);
      expect(fallback('can you make it light').theme, ThemeMode.light);
      expect(fallback('ऐप हिन्दी भाषा में चलाओ').language, 'hi');
      expect(fallback('back to the home screen').action, VoiceAction.openHome);
    });

    test('budget with and without an amount', () {
      final hindi = fallback('बजट 15 हज़ार रखो');
      expect(hindi.action, VoiceAction.setBudget);
      expect(hindi.budget, 15000);
      expect(fallback('set my budget to 20,000').budget, 20000);
      expect(fallback('budget 1.5 lakh').budget, 150000);
      expect(fallback('बजट बदलना है').budget, isNull);
      expect(fallback('budget 0').budget, isNull);
    });

    test('anything else is unknown', () {
      expect(fallback('नमस्ते').action, VoiceAction.unknown);
      expect(fallback('blah blah').action, VoiceAction.unknown);
      expect(fallback('   ').action, VoiceAction.unknown);
    });

    test('keeps the original text', () {
      expect(fallback('kal swiggy pe 450').text, 'kal swiggy pe 450');
    });
  });

  test('parseBudget reads Devanagari digits and "k"', () {
    expect(CommandRules.parseBudget('बजट १५००० रखो'), 15000);
    expect(CommandRules.parseBudget('budget 20k'), 20000);
    expect(CommandRules.parseBudget('no number here'), isNull);
    expect(CommandRules.parseBudget('budget 50000000'), isNull);
  });
}
