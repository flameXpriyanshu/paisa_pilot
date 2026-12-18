import 'dart:async';

import 'package:dio/dio.dart';

import '../di/injection.dart';

/// Wakes the server before the user needs it.
///
/// Cloud Run puts an idle server to sleep, and the first request after that
/// waits several seconds for it to start. A cheap `GET /health` fired when
/// the user is about to talk to the AI (app start, the voice sheet, the Add
/// sheet, Ask) hides most of that wait.
///
/// Fire-and-forget: it never throws, never shows anything, and pings at
/// most once per [minGap], so opening sheets repeatedly costs nothing.
class ServerWarmup {
  ServerWarmup(
    this._dio, {
    this.minGap = const Duration(minutes: 5),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// A plain Dio without the auth interceptor: /health needs no token, and
  /// a warm-up must not wait for one.
  final Dio _dio;
  final Duration minGap;
  final DateTime Function() _clock;
  DateTime? _last;

  /// Pings the server unless it was pinged within [minGap].
  void ping() {
    final now = _clock();
    final last = _last;
    if (last != null && now.difference(last) < minGap) return;
    _last = now;
    unawaited(
      _dio
          .get<void>(
            '/health',
            options: Options(receiveTimeout: const Duration(seconds: 15)),
          )
          .then<void>((_) {}, onError: (Object _) {}),
    );
  }
}

/// [ServerWarmup.ping] when one is registered (not in widget tests).
void warmUpServer() {
  if (getIt.isRegistered<ServerWarmup>()) getIt<ServerWarmup>().ping();
}
