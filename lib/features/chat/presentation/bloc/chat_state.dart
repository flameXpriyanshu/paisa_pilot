import 'package:equatable/equatable.dart';

import '../../../expenses/data/expense.dart';

enum ChatRole { user, assistant }

/// One bubble in the conversation.
class ChatMessage extends Equatable {
  const ChatMessage({
    required this.role,
    this.text = '',
    this.expenses = const [],
    this.isError = false,
    this.canRetry = false,
  });

  const ChatMessage.user(this.text)
    : role = ChatRole.user,
      expenses = const [],
      isError = false,
      canRetry = false;

  /// An empty answer that tokens are appended to as they stream in.
  const ChatMessage.pendingAnswer()
    : role = ChatRole.assistant,
      text = '',
      expenses = const [],
      isError = false,
      canRetry = false;

  final ChatRole role;
  final String text;

  /// Up to 5 expenses the agent found, shown as tappable rows.
  final List<Expense> expenses;

  /// True when [text] is an error message, not an answer.
  final bool isError;
  final bool canRetry;

  ChatMessage copyWith({
    String? text,
    List<Expense>? expenses,
    bool? isError,
    bool? canRetry,
  }) {
    return ChatMessage(
      role: role,
      text: text ?? this.text,
      expenses: expenses ?? this.expenses,
      isError: isError ?? this.isError,
      canRetry: canRetry ?? this.canRetry,
    );
  }

  @override
  List<Object?> get props => [role, text, expenses, isError, canRetry];
}

enum ChatStatus { idle, streaming, failure }

class ChatState extends Equatable {
  const ChatState({
    this.messages = const [],
    this.status = ChatStatus.idle,
    this.statusText,
  });

  /// Oldest first.
  final List<ChatMessage> messages;
  final ChatStatus status;

  /// The status line with a spinner, shown until the first token arrives.
  final String? statusText;

  /// While true, the send button is disabled.
  bool get isStreaming => status == ChatStatus.streaming;

  ChatState copyWith({
    List<ChatMessage>? messages,
    ChatStatus? status,
    Object? statusText = _keep,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      status: status ?? this.status,
      statusText: identical(statusText, _keep)
          ? this.statusText
          : statusText as String?,
    );
  }

  @override
  List<Object?> get props => [messages, status, statusText];
}

const Object _keep = Object();
