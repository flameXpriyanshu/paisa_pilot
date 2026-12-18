import 'package:flutter/material.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';

/// The user's words in big type as they speak, or a faint "Try …" hint
/// before they start. Big text makes it obvious the app is following.
class LiveTranscript extends StatelessWidget {
  const LiveTranscript({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final empty = text.trim().isEmpty;
    return AnimatedSwitcher(
      duration: Motion.fast,
      child: Text(
        empty ? Strings.commandTryHint : '“${text.trim()}”',
        // A new key only when switching between hint and words, so live
        // words update in place instead of cross-fading every syllable.
        key: ValueKey(empty),
        textAlign: TextAlign.center,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: empty
            ? context.text.bodyLarge?.copyWith(
                color: context.colors.onSurfaceVariant,
              )
            : context.text.headlineSmall?.copyWith(height: 1.3),
      ),
    );
  }
}
