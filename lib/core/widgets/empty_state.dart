import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'icon_bubble.dart';

/// Centred icon in a soft circle, an optional title, a message and an
/// optional button.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.icon = Icons.receipt_long_outlined,
    this.actionLabel,
    this.onAction,
    this.title,
  });

  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Bold line above [message]. Optional, so older call sites keep working.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final heading = title;
    final label = actionLabel;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Gap.l),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconBubble(icon: icon, color: context.colors.primary),
              const SizedBox(height: Gap.l),
              if (heading != null) ...[
                Text(
                  heading,
                  textAlign: TextAlign.center,
                  style: text.titleLarge,
                ),
                const SizedBox(height: Gap.s),
              ],
              Text(
                message,
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              if (label != null && onAction != null) ...[
                const SizedBox(height: Gap.l),
                FilledButton.icon(
                  // Sized to its label, not stretched like a form button.
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                  onPressed: onAction,
                  icon: const Icon(Icons.add),
                  label: Text(label),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
