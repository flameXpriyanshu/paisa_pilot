import 'package:flutter/material.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/voice/voice_service.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../data/settings_repository.dart';

/// Speaks a short greeting in the chosen language, so the user hears what
/// answers will sound like before turning "Read answers aloud" on.
class TestVoiceButton extends StatelessWidget {
  const TestVoiceButton({super.key, required this.voice, required this.locale});

  final VoiceService voice;

  /// "hi-IN" or "en-IN", from Settings.
  final String locale;

  Future<void> _play() async {
    final sample = locale == SettingsRepository.hindi
        ? Strings.settingsVoiceSampleHindi
        : Strings.settingsVoiceSampleEnglish;
    try {
      await voice.speak(sample, locale: locale);
    } catch (_) {
      // e.g. the phone has no voice for this language installed.
      showAppSnackBar(Strings.settingsVoiceFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Gap.m),
      child: FilledButton.tonalIcon(
        onPressed: _play,
        icon: const Icon(Icons.play_circle_outline_rounded),
        label: Text(Strings.settingsTestVoice),
      ),
    );
  }
}
