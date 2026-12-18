import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/features/settings/data/settings_repository.dart';
import 'package:paisa_pilot/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A real repository over in-memory prefs: the cubit's job is to mirror
/// what is saved, so a mock would only test the mock.
Future<SettingsRepository> _settings([
  Map<String, Object> saved = const {},
  Brightness phone = Brightness.light,
]) async {
  SharedPreferences.setMockInitialValues(saved);
  return SettingsRepository(
    await SharedPreferences.getInstance(),
    platformBrightness: () => phone,
  );
}

void main() {
  test('starts from the saved theme', () async {
    final cubit = ThemeCubit(await _settings({'theme_mode': 'dark'}));
    expect(cubit.state, ThemeMode.dark);
    await cubit.close();
  });

  test('starts from the phone'
      's brightness when nothing is saved', () async {
    final light = ThemeCubit(await _settings());
    expect(light.state, ThemeMode.light);
    await light.close();
    final dark = ThemeCubit(await _settings(const {}, Brightness.dark));
    expect(dark.state, ThemeMode.dark);
    await dark.close();
  });

  test('an old saved "system" becomes light or dark', () async {
    final settings = await _settings(const {
      'theme_mode': 'system',
    }, Brightness.dark);
    final cubit = ThemeCubit(settings);
    expect(cubit.state, ThemeMode.dark);
    // Asking for system saves the phone's current choice instead.
    await cubit.setThemeMode(ThemeMode.system);
    expect(cubit.state, ThemeMode.dark);
    expect(settings.themeMode, ThemeMode.dark);
    await cubit.close();
  });

  group('setThemeMode', () {
    late SettingsRepository settings;
    setUp(() async => settings = await _settings());

    blocTest<ThemeCubit, ThemeMode>(
      'applies the mode once and saves it',
      build: () => ThemeCubit(settings),
      act: (cubit) => cubit.setThemeMode(ThemeMode.light),
      // Once: the save's change event re-reads the same value.
      expect: () => [ThemeMode.light],
      verify: (_) => expect(settings.themeMode, ThemeMode.light),
    );
  });

  test('updates when the theme is saved elsewhere', () async {
    final settings = await _settings();
    final cubit = ThemeCubit(settings);

    await settings.setThemeMode(ThemeMode.dark);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, ThemeMode.dark);
    await cubit.close();
  });
}
