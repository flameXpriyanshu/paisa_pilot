import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/gradient_card.dart';

/// "+ Set a monthly budget": a quiet, see-through pill on the hero card.
/// Present enough to discover, light enough not to compete with the total.
class SetBudgetButton extends StatelessWidget {
  const SetBudgetButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const foreground = GradientCard.foreground;
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.savings_outlined, size: 18),
      label: Text(Strings.homeSetBudget),
      style: TextButton.styleFrom(
        foregroundColor: foreground,
        backgroundColor: foreground.withValues(alpha: 0.14),
        // 44 px tall: a comfortable touch target.
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: Gap.m),
        shape: const StadiumBorder(),
      ),
    );
  }
}
