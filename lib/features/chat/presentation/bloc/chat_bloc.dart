import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_failure.dart';
import '../../../../core/strings.dart';
import '../../data/chat_repository.dart';
import 'chat_event.dart';
import 'chat_state.dart';

/// The Ask screen's state. A Bloc (not a Cubit) because most changes come
/// from a stream of server events, not from taps: each server event becomes
/// a named Bloc event that is easy to trace, log and test.
///
/// Flow: [ChatMessageSent] opens the SSE stream. A subscription turns each
/// server event into [ChatStatusReceived], [ChatTokenReceived],
/// [ChatExpensesReceived], [ChatCompleted] or [ChatFailed]. The
/// subscription is cancelled in [close], so a closed screen stops
/// listening.
class ChatBloc extends Bloc<ChatEvent, ChatState> {
  ChatBloc(this._repository) : super(const ChatState()) {
    on<ChatMessageSent>(_onMessageSent);
    on<ChatStatusReceived>(_onStatusReceived);
    on<ChatTokenReceived>(_onTokenReceived);
    on<ChatExpensesReceived>(_onExpensesReceived);
    on<ChatCompleted>(_onCompleted);
    on<ChatFailed>(_onFailed);
    on<ChatRetried>(_onRetried);
  }

  static const maxQuestionLength = 500;

  /// The server only uses the last 6 messages as context.
  static const historyLength = 6;

  final ChatRepository _repository;
  StreamSubscription<ChatStreamEvent>? _subscription;

  void _onMessageSent(ChatMessageSent event, Emitter<ChatState> emit) {
    final question = event.text.trim();
    // Ignored while an answer is streaming: the same job
    // `transformer: droppable()` would do.
    if (question.isEmpty ||
        question.length > maxQuestionLength ||
        state.isStreaming) {
      return;
    }
    final history = _historyOf(state.messages);
    emit(
      state.copyWith(
        messages: [
          ...state.messages,
          ChatMessage.user(question),
          const ChatMessage.pendingAnswer(),
        ],
        status: ChatStatus.streaming,
        statusText: Strings.askThinking,
      ),
    );
    _ask(question, history);
  }

  void _onRetried(ChatRetried event, Emitter<ChatState> emit) {
    final messages = [...state.messages];
    if (state.isStreaming || messages.length < 2 || !messages.last.isError) {
      return;
    }
    messages.removeLast(); // the error card
    final question = messages.last.text;
    final history = _historyOf(messages.sublist(0, messages.length - 1));
    emit(
      state.copyWith(
        messages: [...messages, const ChatMessage.pendingAnswer()],
        status: ChatStatus.streaming,
        statusText: Strings.askThinking,
      ),
    );
    _ask(question, history);
  }

  void _ask(String question, List<ChatTurn> history) {
    unawaited(_subscription?.cancel());
    _subscription = _repository
        .ask(message: question, history: history)
        .listen(
          (event) => add(switch (event) {
            ChatStatusUpdate(:final text) => ChatStatusReceived(text),
            ChatTextChunk(:final text) => ChatTokenReceived(text),
            ChatMatchingExpenses(:final items) => ChatExpensesReceived(items),
            ChatAnswerDone() => const ChatCompleted(),
          }),
          onError: (Object error) => add(ChatFailed(ApiFailure.from(error))),
          cancelOnError: true,
        );
  }

  void _onStatusReceived(ChatStatusReceived event, Emitter<ChatState> emit) {
    if (!state.isStreaming) return;
    emit(state.copyWith(statusText: event.text));
  }

  void _onTokenReceived(ChatTokenReceived event, Emitter<ChatState> emit) {
    if (!state.isStreaming) return;
    final answer = state.messages.last;
    emit(
      state.copyWith(
        messages: _replaceLast(answer.copyWith(text: answer.text + event.text)),
        statusText: null, // text is arriving: hide the status line
      ),
    );
  }

  void _onExpensesReceived(
    ChatExpensesReceived event,
    Emitter<ChatState> emit,
  ) {
    if (!state.isStreaming) return;
    emit(
      state.copyWith(
        messages: _replaceLast(
          state.messages.last.copyWith(expenses: event.items.take(5).toList()),
        ),
      ),
    );
  }

  void _onCompleted(ChatCompleted event, Emitter<ChatState> emit) {
    if (!state.isStreaming) return;
    if (state.messages.last.text.trim().isEmpty) {
      add(const ChatFailed(ApiFailure(ApiFailureKind.server)));
      return;
    }
    emit(state.copyWith(status: ChatStatus.idle, statusText: null));
  }

  void _onFailed(ChatFailed event, Emitter<ChatState> emit) {
    final failure = event.failure;
    // Server-side failures get the chat's own wording.
    final message =
        failure.kind == ApiFailureKind.server ||
            failure.kind == ApiFailureKind.timeout
        ? Strings.askError
        : failure.message;
    emit(
      state.copyWith(
        messages: _replaceLast(
          ChatMessage(
            role: state.messages.last.role,
            text: message,
            isError: true,
            canRetry: failure.kind != ApiFailureKind.dailyLimit,
          ),
        ),
        status: ChatStatus.failure,
        statusText: null,
      ),
    );
  }

  List<ChatMessage> _replaceLast(ChatMessage message) =>
      [...state.messages]..[state.messages.length - 1] = message;

  /// The last 6 real messages (no error cards), oldest first.
  List<ChatTurn> _historyOf(List<ChatMessage> messages) {
    final turns = [
      for (final m in messages)
        if (!m.isError && m.text.trim().isNotEmpty)
          ChatTurn(role: m.role.name, content: m.text),
    ];
    return turns.length <= historyLength
        ? turns
        : turns.sublist(turns.length - historyLength);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
