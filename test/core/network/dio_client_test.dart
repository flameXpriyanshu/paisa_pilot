import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/network/dio_client.dart';

/// Records each request instead of sending it, and answers `200 {}`.
class _RecordingAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      '{}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  Future<String?> token({bool forceRefresh = false}) async => 'token-1';

  test('every request carries the current app language', () async {
    var language = 'en';
    final adapter = _RecordingAdapter();
    final dio = createDio(
      baseUrl: 'http://test',
      tokenProvider: token,
      onSessionExpired: () {},
      languageProvider: () => language,
    )..httpClientAdapter = adapter;

    await dio.get<void>('/expenses');
    // Switching to Hindi in Settings applies to the very next request.
    language = 'hi';
    await dio.post<void>('/extract', data: {'text': '200 dal tel'});

    expect(adapter.requests.map((r) => r.headers[LanguageInterceptor.header]), [
      'en',
      'hi',
    ]);
    // The language header sits alongside auth, not instead of it.
    expect(adapter.requests.last.headers['Authorization'], 'Bearer token-1');
  });

  test('without a language provider it sends English', () async {
    final adapter = _RecordingAdapter();
    final dio = createDio(
      baseUrl: 'http://test',
      tokenProvider: token,
      onSessionExpired: () {},
    )..httpClientAdapter = adapter;

    await dio.get<void>('/summary');

    expect(adapter.requests.single.headers[LanguageInterceptor.header], 'en');
  });

  test('every request carries the voice gender, female by default', () async {
    var gender = 'male';
    final adapter = _RecordingAdapter();
    final dio = createDio(
      baseUrl: 'http://test',
      tokenProvider: token,
      onSessionExpired: () {},
      voiceGenderProvider: () => gender,
    )..httpClientAdapter = adapter;
    final plain = createDio(
      baseUrl: 'http://test',
      tokenProvider: token,
      onSessionExpired: () {},
    )..httpClientAdapter = adapter;

    await dio.get<void>('/expenses');
    gender = 'female';
    await dio.post<void>('/agent/chat');
    await plain.get<void>('/expenses');

    expect(
      adapter.requests.map((r) => r.headers[LanguageInterceptor.genderHeader]),
      ['male', 'female', 'female'],
    );
    // Next to the language header, not instead of it.
    expect(adapter.requests.first.headers[LanguageInterceptor.header], 'en');
  });
}
