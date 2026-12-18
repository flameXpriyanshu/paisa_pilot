import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import 'settings_icon.dart';

/// One option for [SettingsChoice]: its value, label and optional icon.
typedef SettingsOption<T> = ({T value, String label, IconData? icon});

/// A Settings row for a pick-one setting with few options (theme, voice
/// language): title and help on top, a full-width segmented button below.
///
/// Segments instead of a dropdown: every option is visible and one tap
/// away, and the current choice is obvious at a glance.
class SettingsChoice<T extends Object> extends StatelessWidget {
  const SettingsChoice({
    super.key,
    required this.icon,
    required this.title,
    required this.help,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String help;
  final List<SettingsOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    // Options with their own icons keep them when selected; text-only
    // options show a check instead, so the selection is never colour-only.
    final hasIcons = options.any((option) => option.icon != null);
    return Padding(
      padding: const EdgeInsets.all(Gap.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SettingsIcon(icon),
              const SizedBox(width: Gap.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.titleSmall),
                    const SizedBox(height: 2),
                    Text(help, style: context.text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          SegmentedButton<T>(
            // Fill the card's width, so the segments are wide tap targets.
            expandedInsets: EdgeInsets.zero,
            showSelectedIcon: !hasIcons,
            segments: [
              for (final option in options)
                ButtonSegment<T>(
                  value: option.value,
                  label: Text(option.label),
                  icon: option.icon == null ? null : Icon(option.icon),
                ),
            ],
            selected: {selected},
            onSelectionChanged: (values) => onChanged(values.single),
          ),
        ],
      ),
    );
  }
}
