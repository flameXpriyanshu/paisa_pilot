import 'package:dio/dio.dart';

import '../../../core/network/api_failure.dart';
import 'voice_command.dart';

/// Calls `POST /command`, where the AI works out what a spoken or typed
/// command wants. It only classifies; the app does the action itself.
class CommandRepository {
  CommandRepository(this._dio);

  final Dio _dio;

  /// The server's limit for `text` (docs/API.md).
  static const maxTextLength = 300;

  /// Throws an [ApiFailure] when the request fails. The server already
  /// answers `unknown` when its AI fails, so callers treat both the same.
  Future<VoiceCommand> classify(String text) async {
    final trimmed = text.trim();
    final sent = trimmed.length > maxTextLength
        ? trimmed.substring(0, maxTextLength)
        : trimmed;
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/command',
        data: {'text': sent},
        // The server gives up after 10 s; a command must feel instant, so
        // the app's own rules take over a little after that.
        options: Options(receiveTimeout: const Duration(seconds: 11)),
      );
      return VoiceCommand.fromJson(response.data!, text: trimmed);
    } on DioException catch (e) {
      throw ApiFailure.fromDio(e);
    }
  }
}
