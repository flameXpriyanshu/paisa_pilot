import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/settings/data/settings_repository.dart';
import 'package:paisa_pilot/features/settings/presentation/cubit/language_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A real repository over in-memory prefs, like the ThemeCubit tests.
Future<SettingsRepository> _settings([
  Map<String, Object> saved = const {},
]) async {
  SharedPreferences.setMockInitialValues(saved);
  return SettingsRepository(await SharedPreferences.getInstance());
}

void main() {
  tearDown(() => Strings.language = 'en');

  test('English when nothing is saved', () async {
    final cubit = LanguageCubit(await _settings());
    expect(cubit.state, 'en');
    expect(Strings.language, 'en');
    await cubit.close();
  });

  test('starts from the saved language and applies it to Strings', () async {
    final cubit = LanguageCubit(await _settings({'app_language': 'hi'}));
    expect(cubit.state, 'hi');
    expect(Strings.language, 'hi');
    expect(Strings.addExpense, 'खर्च जोड़ें');
    await cubit.close();
  });

  group('setLanguage', () {
    late SettingsRepository settings;
    setUp(() async => settings = await _settings());

    blocTest<LanguageCubit, String>(
      'applies the language once and saves it',
      build: () => LanguageCubit(settings),
      act: (cubit) => cubit.setLanguage('hi'),
      // Once: the save's change event re-reads the same value.
      expect: () => ['hi'],
      verify: (_) {
        expect(settings.appLanguage, 'hi');
        expect(Strings.language, 'hi');
      },
    );
  });

  test('updates when the language is saved elsewhere', () async {
    final settings = await _settings();
    final cubit = LanguageCubit(settings);

    await settings.setAppLanguage('hi');
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, 'hi');
    expect(Strings.language, 'hi');
    await cubit.close();
  });
}
