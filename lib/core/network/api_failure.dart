import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

import '../strings.dart';

/// The kinds of failure the UI cares about. Each maps to one message.
enum ApiFailureKind {
  offline,
  timeout,
  sessionExpired,
  notFound,
  duplicate,
  validation,
  dailyLimit,
  server,
}

/// One error type for every network call, so cubits never see Dio types.
///
/// Repositories catch [DioException] and rethrow it as an [ApiFailure].
class ApiFailure extends Equatable implements Exception {
  const ApiFailure(this.kind, {this.serverMessage, this.field});

  final ApiFailureKind kind;

  /// The server's user-facing message (used for validation errors).
  final String? serverMessage;

  /// The field a validation error is about, e.g. `amount`.
  final String? field;

  /// The text to show the user.
  String get message => switch (kind) {
    ApiFailureKind.offline => Strings.offline,
    ApiFailureKind.sessionExpired => Strings.sessionExpired,
    ApiFailureKind.duplicate => Strings.duplicateQuestion,
    ApiFailureKind.dailyLimit => Strings.dailyLimit,
    ApiFailureKind.validation =>
      _ownValidationMessage() ?? serverMessage ?? Strings.serverError,
    ApiFailureKind.timeout ||
    ApiFailureKind.notFound ||
    ApiFailureKind.server => Strings.serverError,
  };

  /// The server writes its validation messages in English. In Hindi, a
  /// field we know gets the app's own message for the same rule.
  String? _ownValidationMessage() {
    if (Strings.language != 'hi') return null;
    return switch (field) {
      'amount' => Strings.amountInvalid,
      'merchant' => Strings.merchantInvalid,
      'spent_at' => Strings.dateInvalid,
      'category' => Strings.categoryInvalid,
      'payment_mode' => Strings.paymentModeInvalid,
      'note' => Strings.noteTooLong,
      'question' => Strings.questionTooLong,
      _ => null,
    };
  }

  /// Wraps any error. Already-mapped failures pass through unchanged.
  static ApiFailure from(Object error) => switch (error) {
    ApiFailure() => error,
    DioException() => ApiFailure.fromDio(error),
    _ => const ApiFailure(ApiFailureKind.server),
  };

  /// Maps a Dio error using the status codes in docs/API.md.
  factory ApiFailure.fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
        return const ApiFailure(ApiFailureKind.offline);
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiFailure(ApiFailureKind.timeout);
      case DioExceptionType.badResponse:
        return _fromResponse(error.response);
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return const ApiFailure(ApiFailureKind.server);
    }
  }

  static ApiFailure _fromResponse(Response<dynamic>? response) {
    // Body shape: {"error": {"code": ..., "message": ..., "field": ...}}.
    // Streaming requests have no parsed body, so this can be null.
    final body = response?.data;
    final error = body is Map && body['error'] is Map
        ? body['error'] as Map
        : null;
    final message = error?['message'] as String?;
    final field = error?['field'] as String?;

    return switch (response?.statusCode) {
      401 => const ApiFailure(ApiFailureKind.sessionExpired),
      404 => const ApiFailure(ApiFailureKind.notFound),
      409 => const ApiFailure(ApiFailureKind.duplicate),
      422 => ApiFailure(
        ApiFailureKind.validation,
        serverMessage: message,
        field: field,
      ),
      429 => const ApiFailure(ApiFailureKind.dailyLimit),
      _ => const ApiFailure(ApiFailureKind.server),
    };
  }

  @override
  List<Object?> get props => [kind, serverMessage, field];

  @override
  String toString() => 'ApiFailure($kind, $serverMessage)';
}
