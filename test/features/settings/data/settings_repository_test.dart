import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/settings/data/settings_repository.dart';
import 'package:paisa_pilot/features/settings/presentation/cubit/language_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() {
    Strings.language = 'en';
    Strings.voiceGender = 'female';
  });

  Future<SettingsRepository> settings([
    Map<String, Object> saved = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(saved);
    return SettingsRepository(
      await SharedPreferences.getInstance(),
      platformBrightness: () => Brightness.light,
    );
  }

  test('the voice is female unless male was chosen', () async {
    expect((await settings()).voiceGender, SettingsRepository.female);
    expect(
      (await settings({'voice_gender': 'robot'})).voiceGender,
      SettingsRepository.female,
    );
    final repo = await settings();
    await repo.setVoiceGender(SettingsRepository.male);
    expect(repo.voiceGender, SettingsRepository.male);
  });

  test('only light or dark is ever saved', () async {
    final repo = await settings();
    await repo.setThemeMode(ThemeMode.system);
    expect(repo.themeMode, ThemeMode.light);
    await repo.setThemeMode(ThemeMode.dark);
    expect(repo.themeMode, ThemeMode.dark);
  });

  test('LanguageCubit copies the voice gender into Strings', () async {
    final repo = await settings({'app_language': 'hi'});
    final cubit = LanguageCubit(repo);
    expect(Strings.commandListening, 'सुन रही हूँ…');

    await repo.setVoiceGender(SettingsRepository.male);
    await Future<void>.delayed(Duration.zero);
    expect(Strings.commandListening, 'सुन रहा हूँ…');
    await cubit.close();
  });
}
