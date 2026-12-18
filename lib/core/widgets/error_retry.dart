import 'package:flutter/material.dart';

import '../strings.dart';
import '../theme/app_theme.dart';
import 'icon_bubble.dart';

/// Error message with a Retry button, for screens whose data failed to load.
class ErrorRetry extends StatelessWidget {
  const ErrorRetry({
    super.key,
    required this.message,
    required this.onRetry,
    this.icon = Icons.cloud_off_outlined,
  });

  final String message;
  final VoidCallback onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Gap.l),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconBubble(icon: icon, color: context.colors.error),
              const SizedBox(height: Gap.l),
              Text(
                message,
                textAlign: TextAlign.center,
                style: context.text.bodyLarge,
              ),
              const SizedBox(height: Gap.l),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(minimumSize: const Size(140, 48)),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(Strings.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
