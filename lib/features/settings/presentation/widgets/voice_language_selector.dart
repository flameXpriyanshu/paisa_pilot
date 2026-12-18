import 'package:flutter/material.dart';

import '../../../../core/strings.dart';
import '../../data/settings_repository.dart';
import 'settings_choice.dart';

/// हिन्दी (Hindi) / English for speech-to-text and text-to-speech. Hindi is
/// first and the default: the app is built for Indian users.
class VoiceLanguageSelector extends StatelessWidget {
  const VoiceLanguageSelector({super.key, required this.settings});

  final SettingsRepository settings;

  // A getter, not a constant: the labels follow the app language.
  static List<SettingsOption<String>> get _options => [
    (
      value: SettingsRepository.hindi,
      label: Strings.settingsVoiceHindi,
      icon: null,
    ),
    (
      value: SettingsRepository.english,
      label: Strings.settingsVoiceEnglish,
      icon: null,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SettingsChoice<String>(
      icon: Icons.translate_rounded,
      title: Strings.settingsVoiceLanguage,
      help: Strings.settingsVoiceLanguageHelp,
      options: _options,
      selected: settings.voiceLocale,
      // The screen rebuilds on the repository's `changes` stream.
      onChanged: settings.setVoiceLocale,
    );
  }
}
