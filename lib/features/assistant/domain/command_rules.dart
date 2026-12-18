import 'package:flutter/material.dart' show ThemeMode;

import '../../../core/models/expense_category.dart';
import '../data/voice_command.dart';

/// The app's own understanding of commands, in English, Hindi and Hinglish.
///
/// Used twice:
/// - [quick]: short, obvious commands ("dark mode", "सेटिंग्स", "होम") run
///   at once, without waiting for the server.
/// - [fallback]: when the server answers `unknown` or can't be reached, a
///   few keyword rules still get the common cases right.
///
/// Hindi speech-to-text often writes English words in Devanagari
/// ("ट्रांजैक्शन", "डार्क मोड"), so every word list has both spellings.
abstract final class CommandRules {
  /// A command made only of one known phrase (after polite filler words
  /// like "please", "open", "खोलो", "करो"), or null.
  static VoiceCommand? quick(String text) {
    final words = _words(text).where((w) => !_fillers.contains(w)).toList();
    if (words.isEmpty) return null;
    final phrase = words.join(' ');
    for (final (phrases, build) in _quickPhrases) {
      if (phrases.contains(phrase)) return build(text);
    }
    return null;
  }

  /// Best guess from keywords; [VoiceAction.unknown] when nothing fits.
  static VoiceCommand fallback(String text) {
    final normal = _normalize(text);
    final words = _words(text);
    if (words.isEmpty) return VoiceCommand(VoiceAction.unknown, text: text);
    bool has(Set<String> keys) => _containsAny(normal, words, keys);

    // A question always goes to Ask, even with a number in it ("did I
    // spend more than 5000?").
    if (text.contains('?') || has(_questionWords)) {
      return VoiceCommand(VoiceAction.ask, text: text);
    }
    // Before amounts: "बजट 15 हज़ार रखो" has a number but isn't a spend.
    if (has(_budgetWords)) {
      return VoiceCommand(
        VoiceAction.setBudget,
        text: text,
        budget: parseBudget(text),
      );
    }
    if (_hasAmount(normal, words)) {
      return VoiceCommand(VoiceAction.addExpense, text: text);
    }
    if (has(_addWords) || words.any((w) => w.startsWith('जोड'))) {
      return VoiceCommand(VoiceAction.openAdd, text: text);
    }
    if (has(_darkWords)) {
      return VoiceCommand(
        VoiceAction.setTheme,
        text: text,
        theme: ThemeMode.dark,
      );
    }
    if (has(_lightWords)) {
      return VoiceCommand(
        VoiceAction.setTheme,
        text: text,
        theme: ThemeMode.light,
      );
    }
    if (has(_hindiWords)) {
      return VoiceCommand(VoiceAction.setLanguage, text: text, language: 'hi');
    }
    if (has(_englishWords)) {
      return VoiceCommand(VoiceAction.setLanguage, text: text, language: 'en');
    }
    if (has(_settingsWords)) {
      return VoiceCommand(VoiceAction.openSettings, text: text);
    }
    // After theme, language and settings: "show" is in this list, and
    // "show settings" should open Settings.
    if (has(_transactionWords)) {
      return VoiceCommand(
        VoiceAction.showTransactions,
        text: text,
        category: _categoryIn(normal, words),
      );
    }
    if (has(_homeWords)) {
      return VoiceCommand(VoiceAction.openHome, text: text);
    }
    return VoiceCommand(VoiceAction.unknown, text: text);
  }

  /// "15 हज़ार" → 15000, "20000" → 20000, "1.5 lakh" → 150000, "20k" →
  /// 20000. Null when there is no number or it is outside ₹1 to ₹1 crore.
  static double? parseBudget(String text) {
    final normal = _normalize(text).replaceAllMapped(
      _devanagariDigit,
      (m) => '${m[0]!.codeUnitAt(0) - 0x966}',
    );
    final match = _number.firstMatch(normal);
    if (match == null) return null;
    final value = double.tryParse(match[1]!.replaceAll(',', ''));
    if (value == null) return null;
    final unit = (match[2] ?? '').trim();
    final multiplier = switch (unit) {
      'k' || 'thousand' || 'हजार' || 'hazar' || 'hazaar' => 1000,
      'lakh' || 'lac' || 'लाख' => 100000,
      'सौ' || 'sau' || 'hundred' => 100,
      _ => 1,
    };
    final rupees = value * multiplier;
    return rupees >= 1 && rupees <= VoiceCommand.maxBudget ? rupees : null;
  }

  // --- Quick phrases ------------------------------------------------------

  static final List<(Set<String>, VoiceCommand Function(String))>
  _quickPhrases = [
    (
      _set(['home', 'go home', 'होम', 'होम पेज', 'home page', 'घर']),
      (t) => VoiceCommand(VoiceAction.openHome, text: t),
    ),
    (
      _set([
        'settings', 'setting', 'सेटिंग्स', 'सेटिंग', 'सेटिंग्ज', //
        'profile', 'प्रोफाइल', 'प्रोफ़ाइल',
      ]),
      (t) => VoiceCommand(VoiceAction.openSettings, text: t),
    ),
    (
      _set([
        'transactions', 'transaction', 'history', 'expenses', //
        'transaction history', 'all transactions', 'all expenses',
        'ट्रांजैक्शन', 'ट्रांजेक्शन', 'ट्रांजैक्शंस', 'ट्रांजेक्शंस',
        'ट्रांजैक्शन्स', 'ट्रांजेक्शन्स', 'लेन देन', 'लेनदेन', 'हिस्ट्री',
        'खर्चे', 'सारे खर्चे', 'सारे लेन देन', 'lenden', 'len den',
      ]),
      (t) => VoiceCommand(VoiceAction.showTransactions, text: t),
    ),
    (
      _set(['dark', 'डार्क']),
      (t) => VoiceCommand(VoiceAction.setTheme, text: t, theme: ThemeMode.dark),
    ),
    (
      _set(['light', 'लाइट']),
      (t) =>
          VoiceCommand(VoiceAction.setTheme, text: t, theme: ThemeMode.light),
    ),
    (
      _set(['hindi', 'हिंदी', 'हिन्दी']),
      (t) => VoiceCommand(VoiceAction.setLanguage, text: t, language: 'hi'),
    ),
    (
      _set(['english', 'इंग्लिश', 'अंग्रेजी', 'अंग्रेज़ी']),
      (t) => VoiceCommand(VoiceAction.setLanguage, text: t, language: 'en'),
    ),
    (
      _set([
        'add', 'add expense', 'new expense', 'add payment', 'new payment', //
        'ऐड', 'नया खर्च', 'खर्च जोड़ें', 'खर्च जोड़ो', 'नया खर्च जोड़ें',
      ]),
      (t) => VoiceCommand(VoiceAction.openAdd, text: t),
    ),
    (
      _set(['budget', 'बजट', 'monthly budget', 'महीने का बजट']),
      (t) => VoiceCommand(VoiceAction.setBudget, text: t),
    ),
  ];

  /// Words that only make a command polite or point at the app; dropped
  /// before matching a quick phrase.
  static final _fillers = _set([
    'please',
    'pls',
    'a',
    'an',
    'open',
    'show',
    'me',
    'my',
    'go',
    'to',
    'the',
    'switch',
    'turn', 'on', 'mode', 'theme', 'app', 'in', 'now', 'set', 'enable', //
    'kholo', 'dikhao', 'karo', 'kar', 'do', 'par', 'pe', 'jao', 'mein', 'mode',
    'प्लीज', 'प्लीज़', 'जरा', 'ज़रा', 'खोलो', 'खोलें', 'खोलिए', 'दिखाओ',
    'दिखाएं', 'दिखाएँ', 'दिखाइए', 'करो', 'करें', 'करिए', 'कर', 'दो', 'दें',
    'पर', 'पे', 'जाओ', 'जाएं', 'जाएँ', 'चलो', 'मेरे', 'मेरा', 'मेरी', 'में',
    'मोड', 'थीम', 'ऐप', 'को', 'है', 'हैं', 'ना', 'जी', 'अब', 'चालू', 'वापस',
  ]);

  // --- Keyword sets for the fallback ---------------------------------------

  static final _questionWords = _set([
    'how', 'what', 'which', 'when', 'where', 'why', 'who', 'did', 'does',
    'kitna', 'kitne', 'kitni', 'kya', 'kab', 'kaun', 'kahan', 'kyun', //
    'कितना', 'कितने', 'कितनी', 'क्या', 'कब', 'कौन', 'कौनसा', 'कहाँ',
    'कहां', 'क्यों',
  ]);

  static final _budgetWords = _set(['budget', 'बजट']);

  static final _addWords = _set([
    'add',
    'ऐड',
    'एड',
    'नया खर्च',
    'new expense',
    'new payment',
    'payment',
    'पेमेंट',
    'jodo',
    'jodna',
    'joden',
  ]);

  static final _transactionWords = _set([
    'transaction',
    'transactions',
    'history',
    'expenses',
    'spends',
    'ट्रांजैक्शन',
    'ट्रांजेक्शन',
    'ट्रांजैक्शंस',
    'ट्रांजेक्शंस',
    'ट्रांजैक्शन्स',
    'ट्रांजेक्शन्स',
    'लेन देन',
    'लेनदेन',
    'हिस्ट्री',
    'खर्चे',
    'lenden',
    'len den',
    'dikhao',
    'दिखाओ',
    'दिखाइए',
    'दिखाएं',
    'show',
  ]);

  static final _darkWords = _set(['dark', 'डार्क', 'night', 'नाइट']);
  static final _lightWords = _set(['light', 'लाइट', 'white', 'व्हाइट']);
  static final _hindiWords = _set(['hindi', 'हिंदी', 'हिन्दी']);
  static final _englishWords = _set([
    'english',
    'इंग्लिश',
    'अंग्रेजी',
    'अंग्रेज़ी',
  ]);
  static final _settingsWords = _set([
    'settings', 'setting', 'सेटिंग्स', 'सेटिंग', 'सेटिंग्ज', 'profile', //
    'प्रोफाइल', 'प्रोफ़ाइल',
  ]);
  static final _homeWords = _set(['home', 'होम']);

  static final _amountWords = _set([
    'rs',
    'rupees',
    'rupee',
    'rupaye',
    'rupay',
    'rupaiye',
    'रुपये',
    'रुपए',
    'रुपया',
    'रुपय',
    'रु',
    'सौ',
    'हजार',
    'हज़ार',
    'sau',
    'hazar',
    'hazaar',
  ]);

  static final Map<ExpenseCategory, Set<String>> _categoryWords = {
    ExpenseCategory.food: _set([
      'food',
      'khana',
      'khane',
      'खाना',
      'खाने',
      'restaurant',
      'फूड',
    ]),
    ExpenseCategory.groceries: _set([
      'grocery',
      'groceries',
      'राशन',
      'किराना',
      'kirana',
      'ration',
      'ग्रोसरी',
    ]),
    ExpenseCategory.transport: _set([
      'transport',
      'travel',
      'cab',
      'auto',
      'ट्रांसपोर्ट',
      'यात्रा',
      'सफर',
      'सफ़र',
      'ऑटो',
      'कैब',
    ]),
    ExpenseCategory.shopping: _set(['shopping', 'शॉपिंग', 'खरीदारी']),
    ExpenseCategory.bills: _set(['bill', 'bills', 'बिल', 'बिजली']),
    ExpenseCategory.entertainment: _set([
      'entertainment',
      'movie',
      'movies',
      'मनोरंजन',
      'फिल्म',
      'फ़िल्म',
      'मूवी',
    ]),
    ExpenseCategory.health: _set([
      'health',
      'medicine',
      'doctor',
      'दवा',
      'दवाई',
      'सेहत',
      'हेल्थ',
      'डॉक्टर',
    ]),
  };

  // --- Text helpers ---------------------------------------------------------

  // A dot only counts as punctuation outside a number ("1.5 lakh").
  static final _punctuation = RegExp(
    r'(?<!\d)\.|\.(?!\d)|[,!?।|"“”‘’:;()\[\]]',
  );
  static final _hyphens = RegExp(r'[-–—_/]');
  static final _spaces = RegExp(r'\s+');
  static final _digitComma = RegExp(r'(?<=\d),(?=\d)');
  static final _digit = RegExp(r'[0-9०-९]');
  static final _devanagariDigit = RegExp(r'[०-९]');
  static final _number = RegExp(
    r'(\d[\d,]*(?:\.\d+)?)\s*(k\b|thousand|हजार|hazaa?r|lakh|lac|लाख|सौ|sau|hundred)?',
  );

  /// Nukta forms (ज़ / ज़) and chandrabindu / anusvara (हूँ / हूं) are
  /// spelled both ways by speech engines; one spelling for each makes the
  /// word lists shorter.
  static String _normalize(String text) {
    final buffer = StringBuffer();
    for (final rune in text.toLowerCase().runes) {
      if (rune == 0x093C) continue; // nukta
      if (rune >= 0x0958 && rune <= 0x095F) {
        // क़ ख़ ग़ ज़ ड़ ढ़ फ़ य़ → the letter without the dot.
        const base = [
          0x0915,
          0x0916,
          0x0917,
          0x091C,
          0x0921,
          0x0922,
          0x092B,
          0x092F,
        ];
        buffer.writeCharCode(base[rune - 0x0958]);
        continue;
      }
      buffer.writeCharCode(rune == 0x0901 ? 0x0902 : rune);
    }
    return buffer
        .toString()
        // "20,000" and "1,00,000" are one number, not two.
        .replaceAll(_digitComma, '')
        .replaceAll('₹', ' rs ')
        .replaceAll(_punctuation, ' ')
        .replaceAll(_hyphens, ' ')
        .replaceAll(_spaces, ' ')
        .trim();
  }

  static List<String> _words(String text) {
    final normal = _normalize(text);
    return normal.isEmpty ? const [] : normal.split(' ');
  }

  static Set<String> _set(List<String> words) => {
    for (final word in words) _normalize(word),
  };

  /// Single words must match a whole word ("home" not in "homemade");
  /// phrases ("लेन देन") match anywhere in the text.
  static bool _containsAny(
    String normal,
    List<String> words,
    Set<String> keys,
  ) {
    for (final key in keys) {
      if (key.contains(' ')
          ? ' $normal '.contains(' $key ')
          : words.contains(key)) {
        return true;
      }
    }
    return false;
  }

  static bool _hasAmount(String normal, List<String> words) =>
      _digit.hasMatch(normal) || _containsAny(normal, words, _amountWords);

  static ExpenseCategory? _categoryIn(String normal, List<String> words) {
    for (final MapEntry(key: category, value: keys) in _categoryWords.entries) {
      if (_containsAny(normal, words, keys)) return category;
    }
    return null;
  }
}
