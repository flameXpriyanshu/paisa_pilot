import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/voice_input_button.dart';
import 'ai_tag.dart';
import 'icon_badge.dart';

/// The main option: type "250 auto rickshaw" and the AI fills the form.
///
/// Wrapped in a thin AI-gradient border so it stands out as the
/// recommended, fastest way to add.
class AiSentenceCard extends StatelessWidget {
  const AiSentenceCard({
    super.key,
    required this.controller,
    required this.errorText,
    required this.onSend,
  });

  final TextEditingController controller;
  final String? errorText;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    // Gradient border trick: a gradient box with 1.5px padding around a
    // card-coloured box.
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppColors.aiGradient,
        borderRadius: BorderRadius.circular(Corners.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(1.5),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.theme.cardTheme.color ?? context.colors.surface,
            borderRadius: BorderRadius.circular(Corners.card - 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(Gap.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Header(),
                const SizedBox(height: Gap.sm),
                _SentenceField(
                  controller: controller,
                  errorText: errorText,
                  onSend: onSend,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const IconBadge(icon: Icons.auto_awesome_rounded, usesAi: true),
        const SizedBox(width: Gap.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      Strings.typeASentence,
                      style: context.text.titleMedium,
                    ),
                  ),
                  const SizedBox(width: Gap.s),
                  const AiTag(),
                ],
              ),
              const SizedBox(height: 2),
              Text(Strings.typeASentenceHint, style: context.text.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

/// Rounded input with a mic and a round gradient send button inside it.
class _SentenceField extends StatelessWidget {
  const _SentenceField({
    required this.controller,
    required this.errorText,
    required this.onSend,
  });

  final TextEditingController controller;
  final String? errorText;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      // Typing is the fastest path, so the keyboard opens straight away.
      autofocus: true,
      maxLength: 500,
      textInputAction: TextInputAction.send,
      textCapitalization: TextCapitalization.sentences,
      onSubmitted: (_) => onSend(),
      style: context.text.bodyLarge,
      decoration: InputDecoration(
        hintText: Strings.voiceAddHint,
        helperText: Strings.voiceAddExample,
        helperMaxLines: 2,
        counterText: '',
        errorText: errorText,
        errorMaxLines: 2,
        fillColor: context.colors.surfaceContainerLow,
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Saying the sentence is as good as typing it: when the user
            // stops talking, it goes to the AI like a tap on Send.
            VoiceInputButton(controller: controller, onFinal: (_) => onSend()),
            Padding(
              padding: const EdgeInsets.all(Gap.xs + 2),
              child: _SendButton(onPressed: onSend),
            ),
          ],
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: Strings.send,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          width: 40,
          height: 40,
          decoration: const ShapeDecoration(
            shape: CircleBorder(),
            gradient: AppColors.aiGradient,
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: const Icon(
              Icons.arrow_upward_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}
