import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/slow_notice.dart';

/// "Checking your expenses…" with a spinner while the agent works.
///
/// The text cross-fades when the server sends a new status, and a shimmer
/// runs across it so the wait visibly "breathes" even between updates. If
/// one status stays for a while (the server waking up), a [SlowNotice]
/// says so.
class AgentStatusLine extends StatelessWidget {
  const AgentStatusLine({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: Gap.s),
            Flexible(
              child: AnimatedSwitcher(
                duration: Motion.medium,
                child: Shimmer.fromColors(
                  // The key makes AnimatedSwitcher treat each status as new.
                  key: ValueKey(text),
                  baseColor: colors.onSurfaceVariant,
                  highlightColor: colors.primary,
                  child: Text(text, style: context.text.labelLarge),
                ),
              ),
            ),
          ],
        ),
        // A new status restarts the clock.
        SlowNotice(key: ValueKey(text)),
      ],
    );
  }
}
