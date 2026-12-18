import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

import '../../../core/network/api_failure.dart';
import '../../../core/network/sse_parser.dart';
import '../../expenses/data/expense.dart';

/// One earlier message, sent as history so follow-up questions work.
class ChatTurn extends Equatable {
  const ChatTurn({required this.role, required this.content});

  /// `user` or `assistant`.
  final String role;
  final String content;

  Map<String, String> toJson() => {'role': role, 'content': content};

  @override
  List<Object?> get props => [role, content];
}

/// What the server streams while it answers (see docs/API.md).
sealed class ChatStreamEvent extends Equatable {
  const ChatStreamEvent();

  @override
  List<Object?> get props => [];
}

/// `status`: what the agent is doing, e.g. "Checking your expenses…".
class ChatStatusUpdate extends ChatStreamEvent {
  const ChatStatusUpdate(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

/// `token`: the next piece of the answer.
class ChatTextChunk extends ChatStreamEvent {
  const ChatTextChunk(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

/// `expenses`: matching expenses to list under the answer.
class ChatMatchingExpenses extends ChatStreamEvent {
  const ChatMatchingExpenses(this.items);

  final List<Expense> items;

  @override
  List<Object?> get props => [items];
}

/// `done`: the answer is complete.
class ChatAnswerDone extends ChatStreamEvent {
  const ChatAnswerDone();
}

/// Opens `POST /agent/chat` as a Server-Sent Events stream and turns each
/// server event into a [ChatStreamEvent]. Errors come out as [ApiFailure].
class ChatRepository {
  ChatRepository(this._dio);

  final Dio _dio;

  Stream<ChatStreamEvent> ask({
    required String message,
    required List<ChatTurn> history,
  }) async* {
    final Response<ResponseBody> response;
    try {
      response = await _dio.post<ResponseBody>(
        '/agent/chat',
        data: {
          'message': message,
          'history': [for (final turn in history) turn.toJson()],
        },
        options: Options(
          responseType: ResponseType.stream,
          headers: {'Accept': 'text/event-stream'},
          // Tool calls can take a few seconds between events.
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
    } on DioException catch (e) {
      throw ApiFailure.fromDio(e);
    }

    try {
      await for (final event in parseSse(response.data!.stream)) {
        final data = event.data.isEmpty
            ? const <String, dynamic>{}
            : jsonDecode(event.data) as Map<String, dynamic>;
        switch (event.event) {
          case 'status':
            yield ChatStatusUpdate(data['text'] as String? ?? '');
          case 'token':
            yield ChatTextChunk(data['text'] as String? ?? '');
          case 'expenses':
            yield ChatMatchingExpenses([
              for (final item in data['items'] as List? ?? const [])
                Expense.fromJson(item as Map<String, dynamic>),
            ]);
          case 'done':
            yield const ChatAnswerDone();
            return;
          case 'error':
            throw const ApiFailure(ApiFailureKind.server);
        }
      }
    } on DioException catch (e) {
      throw ApiFailure.fromDio(e);
    }
    // The connection closed before "done": treat it as a failed answer.
    throw const ApiFailure(ApiFailureKind.server);
  }
}
