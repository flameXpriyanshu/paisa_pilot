import 'package:flutter/material.dart';

import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/chat_state.dart';
import 'assistant_bubble.dart';
import 'user_bubble.dart';

/// The conversation, newest at the bottom.
class MessageList extends StatelessWidget {
  const MessageList({super.key, required this.state});

  final ChatState state;

  @override
  Widget build(BuildContext context) {
    final messages = state.messages;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Bubbles never span the full width, so it's clear who said what.
        final maxBubbleWidth = constraints.maxWidth * 0.82;
        // reverse: true keeps the newest message pinned to the bottom while
        // the answer streams in, with no manual scrolling code.
        return ListView.builder(
          reverse: true,
          padding: EdgeInsets.symmetric(
            horizontal: context.pagePadding,
            vertical: Gap.m,
          ),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final message = messages[messages.length - 1 - index];
            final isLatest = index == 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: Gap.sm),
              child: message.role == ChatRole.user
                  ? UserBubble(text: message.text, maxWidth: maxBubbleWidth)
                  : AssistantBubble(
                      message: message,
                      maxWidth: maxBubbleWidth,
                      statusText: isLatest && state.isStreaming
                          ? state.statusText
                          : null,
                    ),
            );
          },
        );
      },
    );
  }
}
