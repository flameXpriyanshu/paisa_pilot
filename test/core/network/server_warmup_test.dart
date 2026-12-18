import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/network/server_warmup.dart';

/// Counts requests; fails every one when [fail] is set.
class _CountingAdapter implements HttpClientAdapter {
  int calls = 0;
  String? lastPath;
  bool fail = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    lastPath = options.path;
    if (fail) throw StateError('server asleep');
    return ResponseBody.fromString('{"status":"ok"}', 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('pings /health at most once per 5 minutes and never throws', () async {
    var now = DateTime(2026, 12, 18, 9);
    final adapter = _CountingAdapter()..fail = true;
    final warmup = ServerWarmup(
      Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter,
      clock: () => now,
    );

    warmup.ping();
    warmup.ping(); // sheet opened again right away
    await pumpEventQueue();
    expect(adapter.calls, 1);
    expect(adapter.lastPath, '/health');

    now = now.add(const Duration(minutes: 4));
    warmup.ping();
    await pumpEventQueue();
    expect(adapter.calls, 1);

    now = now.add(const Duration(minutes: 2));
    warmup.ping();
    await pumpEventQueue();
    expect(adapter.calls, 2);
  });
}
