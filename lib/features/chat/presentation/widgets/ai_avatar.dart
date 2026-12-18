import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Round AI-gradient badge with a sparkle: the assistant's face in the chat
/// and, at a bigger [size], the hero of the empty state.
class AiAvatar extends StatelessWidget {
  const AiAvatar({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.aiGradient,
        // Only the big version glows; a shadow on every small avatar in a
        // long chat would look busy.
        boxShadow: size > 40 ? AppShadows.hero(AppColors.seed) : null,
      ),
      child: Icon(
        Icons.auto_awesome_rounded,
        color: Colors.white,
        size: size * 0.55,
      ),
    );
  }
}
