import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's preferences, kept on the phone (they are about this device,
/// not about money, so the server doesn't need them): monthly budget, theme
/// and voice.
///
/// One `changes` stream for everything: a cubit listens and re-reads only
/// the values it cares about. Simpler than one stream per setting.
class SettingsRepository {
  SettingsRepository(this._prefs, {Brightness Function()? platformBrightness})
    : _platformBrightness =
          platformBrightness ??
          (() => PlatformDispatcher.instance.platformBrightness);

  final SharedPreferences _prefs;
  final Brightness Function() _platformBrightness;
  final _changes = StreamController<void>.broadcast();

  static const _budgetKey = 'monthly_budget';
  static const _themeKey = 'theme_mode';
  static const _voiceLocaleKey = 'voice_locale';
  static const _autoSpeakKey = 'auto_speak_answers';

  /// Hindi is the default voice: the app is built for Indian users.
  static const hindi = 'hi-IN';
  static const english = 'en-IN';
  static const voiceLocales = [hindi, english];

  /// Fires after any setting changes.
  Stream<void> get changes => _changes.stream;

  // --- Monthly budget (rupees; null = no budget) ---------------------------

  double? get monthlyBudget => _prefs.getDouble(_budgetKey);

  Future<void> setMonthlyBudget(double? rupees) async {
    if (rupees == null) {
      await _prefs.remove(_budgetKey);
    } else {
      await _prefs.setDouble(_budgetKey, rupees);
    }
    _changes.add(null);
  }

  // --- Theme ---------------------------------------------------------------

  /// Light or dark only: users found "System" confusing, so there are two
  /// choices. With nothing saved (or an old saved "system"), the app starts
  /// from the phone's current brightness.
  ThemeMode get themeMode => switch (_prefs.getString(_themeKey)) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => resolveThemeMode(ThemeMode.system),
  };

  /// Turns "system" into the phone's current light or dark.
  ThemeMode resolveThemeMode(ThemeMode mode) => mode != ThemeMode.system
      ? mode
      : _platformBrightness() == Brightness.dark
      ? ThemeMode.dark
      : ThemeMode.light;

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(_themeKey, resolveThemeMode(mode).name);
    _changes.add(null);
  }

  // --- App language ("en" or "hi") ------------------------------------------

  static const _languageKey = 'app_language';
  static const languages = ['en', 'hi'];

  /// The language of the whole interface and of the AI's notes and answers.
  String get appLanguage {
    final saved = _prefs.getString(_languageKey);
    return languages.contains(saved) ? saved! : 'en';
  }

  Future<void> setAppLanguage(String language) async {
    await _prefs.setString(_languageKey, language);
    _changes.add(null);
  }

  // --- Voice ---------------------------------------------------------------

  /// Language for speech-to-text and text-to-speech, e.g. "hi-IN".
  String get voiceLocale {
    final saved = _prefs.getString(_voiceLocaleKey);
    return voiceLocales.contains(saved) ? saved! : hindi;
  }

  Future<void> setVoiceLocale(String locale) async {
    await _prefs.setString(_voiceLocaleKey, locale);
    _changes.add(null);
  }

  static const _voiceGenderKey = 'voice_gender';
  static const female = 'female';
  static const male = 'male';
  static const voiceGenders = [female, male];

  /// The assistant's voice: "female" (default: Google's Hindi voice is
  /// female) or "male". Hindi verbs follow it ("सकती हूँ" / "सकता हूँ"), in
  /// the app's own words and, through `X-Voice-Gender`, in AI answers.
  String get voiceGender {
    final saved = _prefs.getString(_voiceGenderKey);
    return voiceGenders.contains(saved) ? saved! : female;
  }

  Future<void> setVoiceGender(String gender) async {
    await _prefs.setString(_voiceGenderKey, gender);
    _changes.add(null);
  }

  /// Read every Ask answer aloud as soon as it finishes.
  bool get autoSpeakAnswers => _prefs.getBool(_autoSpeakKey) ?? false;

  Future<void> setAutoSpeakAnswers(bool value) async {
    await _prefs.setBool(_autoSpeakKey, value);
    _changes.add(null);
  }
}
