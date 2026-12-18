import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/network/api_failure.dart';
import 'package:paisa_pilot/core/network/dio_client.dart';
import 'package:paisa_pilot/core/network/server_warmup.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/expenses/data/expense_repository.dart';

import '../helpers/fake_network.dart';

/// Answers every request with [status] and counts them.
class _StatusAdapter implements HttpClientAdapter {
  _StatusAdapter(this.status);

  final int status;
  var count = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    count++;
    return ResponseBody.fromString(
      '{}',
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  tearDown(() => Strings.language = 'en');

  group('session (401)', () {
    test('one token refresh, one retry, then signed out: no loop', () async {
      var refreshes = 0;
      var expired = 0;
      final adapter = _StatusAdapter(401);
      final dio = createDio(
        baseUrl: 'http://test',
        tokenProvider: ({bool forceRefresh = false}) async {
          if (forceRefresh) refreshes++;
          return 'token';
        },
        onSessionExpired: () => expired++,
      )..httpClientAdapter = adapter;

      await expectLater(
        ExpenseRepository(dio).summary(DateTime(2026, 12)),
        throwsA(const ApiFailure(ApiFailureKind.sessionExpired)),
      );
      expect(adapter.count, 2); // the request and one retry
      expect(refreshes, 1);
      expect(expired, 1);
    });

    test('the token cannot be refreshed: signed out right away', () async {
      var expired = 0;
      final adapter = _StatusAdapter(401);
      final dio = createDio(
        baseUrl: 'http://test',
        tokenProvider: ({bool forceRefresh = false}) async =>
            forceRefresh ? null : 'old',
        onSessionExpired: () => expired++,
      )..httpClientAdapter = adapter;

      await expectLater(
        ExpenseRepository(dio).summary(DateTime(2026, 12)),
        throwsA(isA<ApiFailure>()),
      );
      expect(adapter.count, 1);
      expect(expired, 1);
    });

    test('offline while getting a token: the offline message', () async {
      final dio = createDio(
        baseUrl: 'http://test',
        // Firebase throws when it must refresh the token with no internet.
        tokenProvider: ({bool forceRefresh = false}) async =>
            throw Exception('network-request-failed'),
        onSessionExpired: () {},
      )..httpClientAdapter = _StatusAdapter(200);

      await expectLater(
        ExpenseRepository(dio).summary(DateTime(2026, 12)),
        throwsA(const ApiFailure(ApiFailureKind.offline)),
      );
    });
  });

  group('error messages', () {
    for (final language in ['en', 'hi']) {
      test('every kind has a message ($language)', () {
        Strings.language = language;
        for (final kind in ApiFailureKind.values) {
          expect(ApiFailure(kind).message, isNotEmpty, reason: '$kind');
        }
      });
    }

    test('timeouts and cancel are friendly server errors', () {
      final options = RequestOptions(path: '/summary');
      for (final type in [
        DioExceptionType.receiveTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.cancel,
      ]) {
        final failure = ApiFailure.fromDio(
          DioException(requestOptions: options, type: type),
        );
        expect(failure.message, Strings.serverError, reason: '$type');
      }
      expect(
        ApiFailure.fromDio(
          DioException(
            requestOptions: options,
            type: DioExceptionType.connectionTimeout,
          ),
        ).kind,
        ApiFailureKind.offline,
      );
    });

    test('503 is a server error', () async {
      final net = FakeNetwork()..statusFor['/summary'] = 503;
      await expectLater(
        ExpenseRepository(net.dio).summary(DateTime(2026, 12)),
        throwsA(const ApiFailure(ApiFailureKind.server)),
      );
    });
  });

  test('warm-up offline: silently ignored, no throw', () async {
    final net = FakeNetwork()..online = false;
    final warmup = ServerWarmup(net.dio);
    expect(warmup.ping, returnsNormally);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(net.calls, ['/health']);
  });
}
