import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/network/api_failure.dart';
import 'package:paisa_pilot/core/strings.dart';

DioException badResponse(int status, [Object? data]) {
  final options = RequestOptions(path: '/expenses');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status, data: data),
  );
}

void main() {
  test('maps status codes from docs/API.md', () {
    expect(
      ApiFailure.fromDio(badResponse(401)).kind,
      ApiFailureKind.sessionExpired,
    );
    expect(ApiFailure.fromDio(badResponse(404)).kind, ApiFailureKind.notFound);
    expect(ApiFailure.fromDio(badResponse(409)).kind, ApiFailureKind.duplicate);
    expect(
      ApiFailure.fromDio(badResponse(429)).kind,
      ApiFailureKind.dailyLimit,
    );
    expect(ApiFailure.fromDio(badResponse(500)).kind, ApiFailureKind.server);
  });

  test('reads the validation message and field', () {
    final failure = ApiFailure.fromDio(
      badResponse(422, {
        'error': {
          'code': 'validation_error',
          'message': Strings.amountInvalid,
          'field': 'amount',
        },
      }),
    );
    expect(failure.kind, ApiFailureKind.validation);
    expect(failure.message, Strings.amountInvalid);
    expect(failure.field, 'amount');
  });

  test('no connection means offline', () {
    final failure = ApiFailure.fromDio(
      DioException(
        requestOptions: RequestOptions(path: '/'),
        type: DioExceptionType.connectionError,
      ),
    );
    expect(failure.message, Strings.offline);
  });

  test('unknown errors become a server error', () {
    expect(ApiFailure.from(StateError('boom')).message, Strings.serverError);
  });
}
