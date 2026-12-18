import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/speak_button.dart';
import '../bloc/chat_bloc.dart';
import '../bloc/chat_event.dart';
import '../bloc/chat_state.dart';
import 'agent_status_line.dart';
import 'ai_avatar.dart';
import 'answer_expenses.dart';

/// The agent's answer: AI avatar on the left, then a card-coloured bubble
/// with the status line, the streamed text, the matching expenses, or an
/// error with Retry. A finished answer gets a small "read aloud" button.
class AssistantBubble extends StatelessWidget {
  const AssistantBubble({
    super.key,
    required this.message,
    required this.maxWidth,
    required this.statusText,
  });

  final ChatMessage message;
  final double maxWidth;

  /// Non-null only on the latest answer while the agent is working.
  final String? statusText;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final statusText = this.statusText;
    // `identical`: the list passes the bloc's own message objects, and two
    // answers can have equal text.
    final stillStreaming = context.select(
      (ChatBloc bloc) =>
          bloc.state.isStreaming &&
          identical(bloc.state.messages.lastOrNull, message),
    );
    final canSpeak =
        !stillStreaming && !message.isError && message.text.trim().isNotEmpty;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const AiAvatar(),
        const SizedBox(width: Gap.s),
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.theme.cardTheme.color ?? colors.surface,
                border: Border.all(
                  color: message.isError
                      ? colors.error.withValues(alpha: 0.4)
                      : colors.outlineVariant.withValues(alpha: 0.5),
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(Corners.card + 2),
                  topRight: Radius.circular(Corners.card + 2),
                  bottomRight: Radius.circular(Corners.card + 2),
                  bottomLeft: Radius.circular(Gap.xs),
                ),
                boxShadow: AppShadows.card(context.theme.brightness),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.m - 2,
                  Gap.sm - 2,
                  Gap.m - 2,
                  Gap.sm - 2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSize(
                      duration: Motion.medium,
                      curve: Motion.curve,
                      child: statusText != null
                          ? AgentStatusLine(text: statusText)
                          : const SizedBox.shrink(),
                    ),
                    if (message.text.isNotEmpty)
                      Text(
                        message.text,
                        style: context.text.bodyLarge?.copyWith(
                          color: message.isError ? colors.error : null,
                        ),
                      ),
                    if (message.isError && message.canRetry)
                      Padding(
                        padding: const EdgeInsets.only(top: Gap.xs),
                        child: TextButton.icon(
                          onPressed: () =>
                              context.read<ChatBloc>().add(const ChatRetried()),
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(Strings.retry),
                        ),
                      ),
                    if (message.expenses.isNotEmpty)
                      AnswerExpenses(expenses: message.expenses),
                    if (canSpeak) SpeakButton(text: message.text),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
