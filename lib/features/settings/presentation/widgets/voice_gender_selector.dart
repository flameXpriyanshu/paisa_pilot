import 'package:flutter/material.dart';

import '../../data/settings_repository.dart';
import '../../../../core/strings.dart';
import 'settings_choice.dart';

/// Female / Male for the assistant's voice. Hindi grammar follows it
/// ("बता सकती हूँ" / "बता सकता हूँ"): the app's own lines, the AI's answers
/// (X-Voice-Gender) and, where the phone offers one, the TTS voice.
class VoiceGenderSelector extends StatelessWidget {
  const VoiceGenderSelector({super.key, required this.settings});

  final SettingsRepository settings;

  // A getter, not a constant: the labels follow the app language.
  static List<SettingsOption<String>> get _options => [
    (
      value: SettingsRepository.female,
      label: Strings.settingsVoiceFemale,
      icon: Icons.face_3_outlined,
    ),
    (
      value: SettingsRepository.male,
      label: Strings.settingsVoiceMale,
      icon: Icons.face_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SettingsChoice<String>(
      icon: Icons.record_voice_over_outlined,
      title: Strings.settingsVoiceGender,
      help: Strings.settingsVoiceGenderHelp,
      options: _options,
      selected: settings.voiceGender,
      // The screen rebuilds on the repository's `changes` stream, and
      // LanguageCubit copies the new value into Strings.
      onChanged: settings.setVoiceGender,
    );
  }
}
