import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/network/server_warmup.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/route_requests.dart';
import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/voice/voice_service.dart';
import '../../../settings/data/settings_repository.dart';
import '../bloc/chat_bloc.dart';
import '../bloc/chat_event.dart';
import '../bloc/chat_state.dart';
import '../widgets/ai_avatar.dart';
import '../widgets/ask_empty_state.dart';
import '../widgets/chat_input_bar.dart';
import '../widgets/message_list.dart';

/// Tab 3: chat with the AI agent about your spending.
///
/// Stateful only for the input controller; the conversation itself lives
/// in [ChatBloc].
class AskScreen extends StatefulWidget {
  const AskScreen({super.key, this.question, this.requestId});

  /// A question from the voice assistant, sent once when Ask opens.
  final String? question;

  /// Makes [question] one-shot (see RouteRequests).
  final String? requestId;

  @override
  State<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends State<AskScreen> {
  final _input = TextEditingController();

  @override
  void initState() {
    super.initState();
    warmUpServer(); // a sleeping server would delay the first answer
    _askRequested();
  }

  @override
  void didUpdateWidget(AskScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The tab stays alive, so a second voice question arrives here.
    _askRequested();
  }

  void _askRequested() {
    final question = widget.question?.trim() ?? '';
    if (question.isEmpty || !RouteRequests.consume(widget.requestId)) return;
    // After this frame: sending rebuilds this screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (context.read<ChatBloc>().state.isStreaming) {
        // Still answering the last one: keep it ready to send.
        _input.text = question;
        setState(() {});
      } else {
        _send(question);
      }
    });
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  /// True when an answer just finished streaming. A failure ends in
  /// [ChatStatus.failure] instead, so error cards are never read out.
  static bool _answerFinished(ChatState previous, ChatState current) =>
      previous.isStreaming && current.status == ChatStatus.idle;

  /// Reads the new answer aloud when "Read answers aloud" is on in
  /// Settings. Looked up here, not in the bloc: speaking is a screen
  /// concern, and tests without voice simply skip it.
  void _autoSpeak(BuildContext context, ChatState state) {
    if (!getIt.isRegistered<VoiceService>() ||
        !getIt.isRegistered<SettingsRepository>() ||
        !getIt<SettingsRepository>().autoSpeakAnswers) {
      return;
    }
    final answer = state.messages.lastOrNull;
    if (answer == null || answer.role != ChatRole.assistant) return;
    getIt<VoiceService>().speak(answer.text);
  }

  void _send(String text) {
    final question = text.trim();
    if (question.isEmpty || question.length > ChatBloc.maxQuestionLength) {
      return;
    }
    context.read<ChatBloc>().add(ChatMessageSent(text));
    _input.clear();
    setState(() {}); // disable Send again now the field is empty
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: context.pagePadding,
        title: Row(
          children: [
            const AiAvatar(size: 32),
            const SizedBox(width: Gap.sm),
            Flexible(child: Text(Strings.askTitle)),
          ],
        ),
      ),
      body: ResponsiveCenter(
        child: BlocConsumer<ChatBloc, ChatState>(
          listenWhen: _answerFinished,
          listener: _autoSpeak,
          builder: (context, state) => Column(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: Motion.medium,
                  child: state.messages.isEmpty
                      ? AskEmptyState(onSuggestion: _send)
                      : MessageList(state: state),
                ),
              ),
              ChatInputBar(
                controller: _input,
                streaming: state.isStreaming,
                onChanged: () => setState(() {}),
                onSend: () => _send(_input.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
