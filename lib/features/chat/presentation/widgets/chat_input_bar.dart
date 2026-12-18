import 'package:flutter/material.dart';

import '../../../../core/responsive/responsive.dart';
import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/voice_input_button.dart';
import '../bloc/chat_bloc.dart';

/// Rounded question field (with a mic inside) plus a round send button,
/// pinned to the bottom. Send is disabled while an answer streams, for an
/// empty question, or when the question is over the length limit.
///
/// A spoken question is sent as soon as the user stops talking, like a
/// voice assistant; if it can't be sent yet it just stays in the field.
/// Send works while still listening too: it sends the words so far and
/// the mic stops (VoiceInputButton notices the field being cleared).
class ChatInputBar extends StatelessWidget {
  const ChatInputBar({
    super.key,
    required this.controller,
    required this.streaming,
    required this.onChanged,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool streaming;
  final VoidCallback onChanged;
  final VoidCallback onSend;

  /// Re-checks the rules with the spoken text, since this widget was built
  /// before the user started talking.
  void _sendSpoken(String question) {
    final length = question.trim().length;
    if (!streaming && length > 0 && length <= ChatBloc.maxQuestionLength) {
      onSend();
    } else {
      onChanged(); // refresh Send and the length error
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilt from the controller itself, not only on typing: live words
    // from the mic fill the field and must turn Send on at once.
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _bar(context),
    );
  }

  Widget _bar(BuildContext context) {
    final length = controller.text.trim().length;
    final tooLong = length > ChatBloc.maxQuestionLength;
    final canSend = !streaming && length > 0 && !tooLong;
    final pill = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Corners.hero),
      borderSide: BorderSide(color: context.colors.outlineVariant),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          context.pagePadding,
          Gap.s,
          context.pagePadding,
          Gap.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => onChanged(),
                onSubmitted: (_) => canSend ? onSend() : null,
                decoration: InputDecoration(
                  hintText: Strings.askInputHint,
                  errorText: tooLong ? Strings.questionTooLong : null,
                  border: pill,
                  enabledBorder: pill,
                  focusedBorder: pill.copyWith(
                    borderSide: BorderSide(
                      color: context.colors.primary,
                      width: 1.6,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: Gap.m + 2,
                    vertical: Gap.sm + 2,
                  ),
                  suffixIcon: VoiceInputButton(
                    controller: controller,
                    onFinal: _sendSpoken,
                  ),
                ),
              ),
            ),
            const SizedBox(width: Gap.s),
            AnimatedScale(
              // A small "pop" when the button becomes usable draws the eye.
              scale: canSend ? 1 : 0.92,
              duration: Motion.fast,
              child: IconButton.filled(
                tooltip: Strings.send,
                iconSize: 24,
                constraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
                onPressed: canSend ? onSend : null,
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
