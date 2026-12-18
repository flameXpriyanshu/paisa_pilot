import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import 'ai_tag.dart';
import 'check_this_badge.dart';

/// A labelled block on Confirm: label (plus "Check this" when the AI was
/// unsure, or "Filled by AI" when it wrote the value), the field itself,
/// then an inline error if there is one.
///
/// Text fields show their own error through InputDecoration; chip and
/// segmented pickers have no decoration, so they pass [error] here.
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    required this.label,
    required this.child,
    this.low = false,
    this.error,
    this.outlineWhenLow = false,
    this.aiFilled = false,
  });

  final String label;
  final Widget child;
  final bool low;
  final String? error;

  /// The AI wrote this value (e.g. the note "Dal and oil"). "Check this"
  /// wins when both apply: a warning matters more than a credit.
  final bool aiFilled;

  /// Pickers get an amber outline when unsure; text fields already draw
  /// their own amber border, so they leave this off.
  final bool outlineWhenLow;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    final showOutline = low && outlineWhenLow;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: context.text.labelLarge?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
            if (low)
              const CheckThisBadge()
            else if (aiFilled)
              AiTag(label: Strings.filledByAi),
          ],
        ),
        const SizedBox(height: Gap.s),
        AnimatedContainer(
          duration: Motion.fast,
          padding: EdgeInsets.all(showOutline ? Gap.s : 0),
          decoration: BoxDecoration(
            border: showOutline
                ? Border.all(color: AppColors.warning, width: 1.5)
                : null,
            borderRadius: BorderRadius.circular(Corners.card),
          ),
          child: child,
        ),
        if (error != null) ...[
          const SizedBox(height: Gap.xs),
          Text(
            error,
            style: context.text.bodySmall?.copyWith(
              color: context.colors.error,
            ),
          ),
        ],
      ],
    );
  }
}

/// Input decoration for Confirm's text fields: amber border when the AI
/// was unsure, red with [error] when validation failed.
///
/// [helper] is a friendly line under the field (e.g. "Where did you buy
/// it?"). Flutter hides it while [error] shows, so the validation message
/// always wins after Save.
InputDecoration confirmFieldDecoration({
  required bool low,
  String? error,
  String? hint,
  String? helper,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) {
  final amber = OutlineInputBorder(
    borderRadius: BorderRadius.circular(Corners.input),
    borderSide: const BorderSide(color: AppColors.warning, width: 1.5),
  );
  return InputDecoration(
    hintText: hint,
    helperText: helper,
    helperMaxLines: 2,
    errorText: error,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    enabledBorder: low ? amber : null,
    focusedBorder: low ? amber : null,
  );
}
