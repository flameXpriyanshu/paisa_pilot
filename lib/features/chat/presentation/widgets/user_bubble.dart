import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// The user's question: primary colour, right-aligned, with a small "tail"
/// (the sharp bottom-right corner) pointing at the sender's side.
class UserBubble extends StatelessWidget {
  const UserBubble({super.key, required this.text, required this.maxWidth});

  final String text;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(Corners.card + 2),
              topRight: Radius.circular(Corners.card + 2),
              bottomLeft: Radius.circular(Corners.card + 2),
              bottomRight: Radius.circular(Gap.xs),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Gap.m - 2,
              vertical: Gap.sm - 2,
            ),
            child: Text(
              text,
              style: context.text.bodyLarge?.copyWith(color: colors.onPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
