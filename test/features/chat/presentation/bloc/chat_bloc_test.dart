import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/network/api_failure.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/chat/data/chat_repository.dart';
import 'package:paisa_pilot/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:paisa_pilot/features/chat/presentation/bloc/chat_event.dart';
import 'package:paisa_pilot/features/chat/presentation/bloc/chat_state.dart';

import '../../../../helpers/fixtures.dart';

void main() {
  late MockChatRepository repository;
  const question = 'How much did I spend on food this month?';
  final dominos = sampleExpense(id: 'd1', merchant: 'Dominos', amount: 890);

  void stubAsk(Stream<ChatStreamEvent> Function() stream) => when(
    () => repository.ask(
      message: any(named: 'message'),
      history: any(named: 'history'),
    ),
  ).thenAnswer((_) => stream());

  setUp(() {
    registerFallbacks();
    repository = MockChatRepository();
  });

  blocTest<ChatBloc, ChatState>(
    'streams status, tokens and expenses into one answer',
    setUp: () => stubAsk(
      () => Stream.fromIterable([
        const ChatStatusUpdate('Searching your expenses…'),
        const ChatTextChunk('You spent '),
        const ChatTextChunk('₹4,750 on food.'),
        ChatMatchingExpenses([dominos]),
        const ChatAnswerDone(),
      ]),
    ),
    build: () => ChatBloc(repository),
    act: (bloc) => bloc.add(const ChatMessageSent(question)),
    wait: const Duration(milliseconds: 20),
    expect: () => [
      ChatState(
        messages: const [
          ChatMessage.user(question),
          ChatMessage.pendingAnswer(),
        ],
        status: ChatStatus.streaming,
        statusText: Strings.askThinking,
      ),
      const ChatState(
        messages: [ChatMessage.user(question), ChatMessage.pendingAnswer()],
        status: ChatStatus.streaming,
        statusText: 'Searching your expenses…',
      ),
      const ChatState(
        messages: [
          ChatMessage.user(question),
          ChatMessage(role: ChatRole.assistant, text: 'You spent '),
        ],
        status: ChatStatus.streaming,
      ),
      const ChatState(
        messages: [
          ChatMessage.user(question),
          ChatMessage(
            role: ChatRole.assistant,
            text: 'You spent ₹4,750 on food.',
          ),
        ],
        status: ChatStatus.streaming,
      ),
      ChatState(
        messages: [
          const ChatMessage.user(question),
          ChatMessage(
            role: ChatRole.assistant,
            text: 'You spent ₹4,750 on food.',
            expenses: [dominos],
          ),
        ],
        status: ChatStatus.streaming,
      ),
      ChatState(
        messages: [
          const ChatMessage.user(question),
          ChatMessage(
            role: ChatRole.assistant,
            text: 'You spent ₹4,750 on food.',
            expenses: [dominos],
          ),
        ],
      ),
    ],
  );

  blocTest<ChatBloc, ChatState>(
    'a failed stream shows the error with Retry',
    setUp: () =>
        stubAsk(() => Stream.error(const ApiFailure(ApiFailureKind.server))),
    build: () => ChatBloc(repository),
    act: (bloc) => bloc.add(const ChatMessageSent(question)),
    wait: const Duration(milliseconds: 20),
    skip: 1,
    expect: () => [
      ChatState(
        messages: [
          const ChatMessage.user(question),
          ChatMessage(
            role: ChatRole.assistant,
            text: Strings.askError,
            isError: true,
            canRetry: true,
          ),
        ],
        status: ChatStatus.failure,
      ),
    ],
  );

  blocTest<ChatBloc, ChatState>(
    'the daily limit has no Retry',
    setUp: () => stubAsk(
      () => Stream.error(const ApiFailure(ApiFailureKind.dailyLimit)),
    ),
    build: () => ChatBloc(repository),
    act: (bloc) => bloc.add(const ChatMessageSent(question)),
    wait: const Duration(milliseconds: 20),
    verify: (bloc) {
      final last = bloc.state.messages.last;
      expect(last.text, Strings.dailyLimit);
      expect(last.canRetry, isFalse);
    },
  );

  blocTest<ChatBloc, ChatState>(
    'Retry asks the same question again',
    setUp: () => stubAsk(
      () => Stream.fromIterable([
        const ChatTextChunk('₹4,750.'),
        const ChatAnswerDone(),
      ]),
    ),
    build: () => ChatBloc(repository),
    seed: () => ChatState(
      messages: [
        const ChatMessage.user(question),
        ChatMessage(
          role: ChatRole.assistant,
          text: Strings.askError,
          isError: true,
          canRetry: true,
        ),
      ],
      status: ChatStatus.failure,
    ),
    act: (bloc) => bloc.add(const ChatRetried()),
    wait: const Duration(milliseconds: 20),
    verify: (bloc) {
      expect(bloc.state.messages, const [
        ChatMessage.user(question),
        ChatMessage(role: ChatRole.assistant, text: '₹4,750.'),
      ]);
      verify(
        () => repository.ask(message: question, history: const []),
      ).called(1);
    },
  );

  blocTest<ChatBloc, ChatState>(
    'sends earlier messages as history, and ignores sends while streaming',
    setUp: () => stubAsk(
      () => Stream.fromIterable([
        const ChatTextChunk('Answer.'),
        const ChatAnswerDone(),
      ]),
    ),
    build: () => ChatBloc(repository),
    act: (bloc) async {
      bloc
        ..add(const ChatMessageSent('First'))
        ..add(const ChatMessageSent('Ignored: still streaming'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      bloc.add(const ChatMessageSent('Second'));
    },
    wait: const Duration(milliseconds: 20),
    verify: (_) {
      verify(
        () => repository.ask(message: 'First', history: const []),
      ).called(1);
      verify(
        () => repository.ask(
          message: 'Second',
          history: const [
            ChatTurn(role: 'user', content: 'First'),
            ChatTurn(role: 'assistant', content: 'Answer.'),
          ],
        ),
      ).called(1);
      verifyNever(
        () => repository.ask(
          message: 'Ignored: still streaming',
          history: any(named: 'history'),
        ),
      );
    },
  );
}
