import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/chat/data/chat_repository.dart';
import 'package:paisa_pilot/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:paisa_pilot/features/chat/presentation/bloc/chat_event.dart';
import 'package:paisa_pilot/features/chat/presentation/bloc/chat_state.dart';

import '../helpers/fake_network.dart';

/// An SSE body that sends [events] and then just stops (no "done").
ResponseBody _sse(List<String> events, {Object? error}) {
  final controller = StreamController<Uint8List>();
  for (final e in events) {
    controller.add(Uint8List.fromList(utf8.encode(e)));
  }
  if (error != null) controller.addError(error);
  unawaited(controller.close());
  return ResponseBody(controller.stream, 200);
}

const _token = 'event: token\ndata: {"text": "You spent "}\n\n';
const _done = 'event: done\ndata: {}\n\n';

void main() {
  late FakeNetwork net;
  late ChatBloc bloc;

  setUp(() {
    net = FakeNetwork();
    bloc = ChatBloc(ChatRepository(net.dio));
  });

  tearDown(() async {
    Strings.language = 'en';
    await bloc.close();
  });

  /// Waits (up to 2 s) for the answer to finish or fail. Timing out here
  /// would mean the screen is stuck on "Thinking…".
  Future<void> settle() async {
    await Future<void>.delayed(Duration.zero);
    for (var i = 0; i < 200 && bloc.state.isStreaming; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(bloc.state.isStreaming, isFalse, reason: 'stuck streaming');
  }

  test('offline: error card with Retry; the question is kept', () async {
    net.online = false;
    bloc.add(const ChatMessageSent('How much on food?'));
    await settle();
    expect(bloc.state.status, ChatStatus.failure);
    expect(bloc.state.messages.first.text, 'How much on food?');
    expect(bloc.state.messages.last.text, Strings.offline);
    expect(bloc.state.messages.last.canRetry, isTrue);

    // Back online: Retry sends the same question again.
    net
      ..online = true
      ..responses['/agent/chat'] = _sse([_token, _done]);
    bloc.add(const ChatRetried());
    await settle();
    expect(bloc.state.status, ChatStatus.idle);
    expect(bloc.state.messages.last.text, 'You spent ');
  });

  test('offline in Hindi: the card is Hindi', () async {
    Strings.language = 'hi';
    net.online = false;
    bloc.add(const ChatMessageSent('खाने पर कितना?'));
    await settle();
    expect(bloc.state.messages.last.text, Strings.offline);
  });

  test('stream closes mid-answer: failure, not stuck streaming', () async {
    net.responses['/agent/chat'] = _sse([_token]);
    bloc.add(const ChatMessageSent('How much on food?'));
    await settle();
    expect(bloc.state.status, ChatStatus.failure);
    expect(bloc.state.messages.last.text, Strings.askError);
    expect(bloc.state.messages.last.canRetry, isTrue);
  });

  test('stream errors mid-answer (connection lost): failure', () async {
    net.responses['/agent/chat'] = _sse([
      _token,
    ], error: const SocketExceptionLike());
    bloc.add(const ChatMessageSent('How much on food?'));
    await settle();
    expect(bloc.state.status, ChatStatus.failure);
    expect(bloc.state.isStreaming, isFalse);
  });

  test('429: the daily limit message, no Retry', () async {
    net.statusFor['/agent/chat'] = 429;
    bloc.add(const ChatMessageSent('How much on food?'));
    await settle();
    expect(bloc.state.messages.last.text, Strings.dailyLimit);
    expect(bloc.state.messages.last.canRetry, isFalse);
  });
}

/// Stands in for the socket error a dropped connection raises.
class SocketExceptionLike implements Exception {
  const SocketExceptionLike();
}
