import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A section title with an optional text action on the right,
/// e.g. "Recent ........ See all".
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.s),
      child: SizedBox(
        // Same height with or without the button, so sections line up.
        height: 40,
        child: Row(
          children: [
            Expanded(child: Text(title, style: context.text.titleMedium)),
            if (label != null && onAction != null)
              TextButton(onPressed: onAction, child: Text(label)),
          ],
        ),
      ),
    );
  }
}
