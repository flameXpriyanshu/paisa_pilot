import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import 'check_this_badge.dart';

/// The amount, big and centred on the brand gradient, like the hero card on
/// Home. It is the one number the user must get right, so it gets the
/// most visual weight on Confirm.
class AmountHeroField extends StatelessWidget {
  const AmountHeroField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.autofocus,
    required this.low,
    this.error,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool autofocus;
  final bool low;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedContainer(
          duration: Motion.fast,
          padding: const EdgeInsets.fromLTRB(Gap.m, Gap.m, Gap.m, Gap.l),
          decoration: BoxDecoration(
            gradient: AppColors.brandGradient,
            borderRadius: BorderRadius.circular(Corners.hero),
            boxShadow: AppShadows.hero(AppColors.seed),
            border: low || error != null
                ? Border.all(
                    color: error != null
                        ? context.colors.error
                        : AppColors.warning,
                    width: 2,
                  )
                : null,
          ),
          child: Column(
            children: [
              _Label(low: low),
              const SizedBox(height: Gap.s),
              _AmountInput(
                controller: controller,
                onChanged: onChanged,
                autofocus: autofocus,
              ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: Gap.s),
            child: Text(
              error,
              textAlign: TextAlign.center,
              style: context.text.bodySmall?.copyWith(
                color: context.colors.error,
              ),
            ),
          ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.low});

  final bool low;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          Strings.amount,
          style: context.text.labelLarge?.copyWith(
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
        if (low) ...[
          const SizedBox(width: Gap.s),
          const CheckThisBadge(onDark: true),
        ],
      ],
    );
  }
}

/// "₹" plus a borderless field that grows with the digits, so the number
/// stays centred instead of hugging the left edge.
class _AmountInput extends StatelessWidget {
  const _AmountInput({
    required this.controller,
    required this.onChanged,
    required this.autofocus,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final digits = context.text.displaySmall?.copyWith(
      color: Colors.white,
      fontSize: 44,
      fontFeatures: AppTypography.tabularFigures,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          '₹',
          style: digits?.copyWith(
            fontSize: 32,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ),
        const SizedBox(width: Gap.xs),
        Flexible(
          child: IntrinsicWidth(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 56),
              child: TextField(
                controller: controller,
                autofocus: autofocus,
                onChanged: onChanged,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textAlign: TextAlign.center,
                cursorColor: Colors.white,
                style: digits,
                decoration: InputDecoration(
                  hintText: '0',
                  hintStyle: digits?.copyWith(
                    color: Colors.white.withValues(alpha: 0.45),
                  ),
                  // The gradient card is the frame; the theme's filled,
                  // outlined input would look like a box inside a box.
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
