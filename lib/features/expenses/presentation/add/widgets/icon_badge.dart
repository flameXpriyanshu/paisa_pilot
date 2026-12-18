import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';

/// A rounded square holding an icon. AI options get the AI gradient with a
/// white icon; the rest get a soft tint of the primary colour, so the user
/// can tell at a glance which options use AI.
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, this.usesAi = false});

  final IconData icon;
  final bool usesAi;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        gradient: usesAi ? AppColors.aiGradient : null,
        color: usesAi ? null : colors.primaryContainer,
        borderRadius: BorderRadius.circular(Corners.input),
      ),
      child: Icon(
        icon,
        color: usesAi ? Colors.white : colors.onPrimaryContainer,
      ),
    );
  }
}
