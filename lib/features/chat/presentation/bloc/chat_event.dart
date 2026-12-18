import 'package:equatable/equatable.dart';

import '../../../../core/network/api_failure.dart';
import '../../../expenses/data/expense.dart';

/// Named events: one for the user's action, one per kind of server event.
/// Each shows up by name in logs and tests, which is why the chat is a Bloc
/// while the simpler screens are Cubits.
sealed class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

/// The user sent a question (typed, or tapped a suggestion chip).
class ChatMessageSent extends ChatEvent {
  const ChatMessageSent(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

/// Server: what the agent is doing ("Searching your expenses…").
class ChatStatusReceived extends ChatEvent {
  const ChatStatusReceived(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

/// Server: the next piece of the answer.
class ChatTokenReceived extends ChatEvent {
  const ChatTokenReceived(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

/// Server: matching expenses to list under the answer.
class ChatExpensesReceived extends ChatEvent {
  const ChatExpensesReceived(this.items);

  final List<Expense> items;

  @override
  List<Object?> get props => [items];
}

/// Server: the answer is complete.
class ChatCompleted extends ChatEvent {
  const ChatCompleted();
}

/// The request or stream failed.
class ChatFailed extends ChatEvent {
  const ChatFailed(this.failure);

  final ApiFailure failure;

  @override
  List<Object?> get props => [failure];
}

/// The user tapped Retry on a failed answer.
class ChatRetried extends ChatEvent {
  const ChatRetried();
}
