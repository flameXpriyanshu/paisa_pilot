import 'package:flutter/material.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import 'settings_icon.dart';

/// Plain-language promises about what happens to the user's data. A money
/// app that uses AI has to earn trust; saying this up front helps.
class PrivacyNotes extends StatelessWidget {
  const PrivacyNotes({super.key});

  // A getter, not a constant: the texts follow the app language.
  static List<({IconData icon, String text})> get _notes => [
    (icon: Icons.visibility_outlined, text: Strings.settingsPrivacyAiText),
    (
      icon: Icons.credit_card_off_outlined,
      text: Strings.settingsPrivacyMasking,
    ),
    (icon: Icons.key_outlined, text: Strings.settingsPrivacyKey),
    (icon: Icons.lock_outline_rounded, text: Strings.settingsPrivacyYours),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Gap.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, note) in _notes.indexed) ...[
            if (index > 0) const SizedBox(height: Gap.sm),
            Row(
              children: [
                // Green: these are reassurances, not settings to change.
                SettingsIcon(note.icon, color: AppColors.success),
                const SizedBox(width: Gap.sm),
                Expanded(
                  child: Text(note.text, style: context.text.bodyMedium),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
