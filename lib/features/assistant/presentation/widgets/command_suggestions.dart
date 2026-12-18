import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Example commands as chips; a tap runs the command, so users learn what
/// the assistant can do without having to guess.
class CommandSuggestions extends StatelessWidget {
  const CommandSuggestions({
    super.key,
    required this.suggestions,
    required this.onSelected,
  });

  final List<String> suggestions;
  final ValueChanged<String> onSelected;

  /// One icon per example, in the order Strings.commandSuggestions lists
  /// them: add, transactions, ask, theme.
  static const _icons = [
    Icons.add_circle_outline_rounded,
    Icons.receipt_long_outlined,
    Icons.auto_awesome_outlined,
    Icons.contrast_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: Gap.s,
      runSpacing: Gap.s,
      children: [
        for (final (index, text) in suggestions.indexed)
          ActionChip(
            avatar: Icon(
              _icons[index % _icons.length],
              size: 18,
              color: context.colors.primary,
            ),
            label: Text(text),
            onPressed: () => onSelected(text),
          ),
      ],
    );
  }
}
