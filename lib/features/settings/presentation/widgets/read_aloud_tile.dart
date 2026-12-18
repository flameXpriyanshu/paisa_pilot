import 'package:flutter/material.dart';

import '../../../../core/strings.dart';
import '../../data/settings_repository.dart';
import 'settings_tile.dart';

/// "Read answers aloud" on/off. The whole row toggles, not just the
/// switch, so it is easy to hit with a thumb.
class ReadAloudTile extends StatelessWidget {
  const ReadAloudTile({super.key, required this.settings});

  final SettingsRepository settings;

  @override
  Widget build(BuildContext context) {
    final on = settings.autoSpeakAnswers;
    return SettingsTile(
      icon: Icons.record_voice_over_outlined,
      title: Strings.settingsReadAloud,
      subtitle: Strings.settingsReadAloudHelp,
      onTap: () => settings.setAutoSpeakAnswers(!on),
      trailing: Switch(value: on, onChanged: settings.setAutoSpeakAnswers),
    );
  }
}
