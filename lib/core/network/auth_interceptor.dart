import 'package:dio/dio.dart';

/// Returns the signed-in user's Firebase ID token, or null when signed out.
/// `forceRefresh: true` asks Firebase for a brand-new token.
typedef TokenProvider = Future<String?> Function({bool forceRefresh});

/// Adds `Authorization: Bearer <token>` to every request.
///
/// On a 401 it refreshes the token once and retries the request. If that
/// also fails, it calls [onSessionExpired] so the app can sign the user out
/// with "Please sign in again."
///
/// This is a plain [Interceptor], not a `QueuedInterceptor`: the retry calls
/// `dio.fetch` from inside `onError`, which would deadlock a queued one.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required Dio dio,
    required TokenProvider tokenProvider,
    required void Function() onSessionExpired,
  }) : _dio = dio,
       _tokenProvider = tokenProvider,
       _onSessionExpired = onSessionExpired;

  final Dio _dio;
  final TokenProvider _tokenProvider;
  final void Function() _onSessionExpired;

  static const _retriedKey = 'authRetried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final token = await _tokenProvider();
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    } catch (error) {
      // Almost always Firebase failing to refresh an expired token with no
      // internet: say "offline", not "something went wrong".
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          type: DioExceptionType.connectionError,
        ),
      );
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isUnauthorized = err.response?.statusCode == 401;
    final alreadyRetried = err.requestOptions.extra[_retriedKey] == true;

    if (!isUnauthorized) return handler.next(err);
    if (alreadyRetried) {
      _onSessionExpired();
      return handler.next(err);
    }

    try {
      final token = await _tokenProvider(forceRefresh: true);
      if (token == null) {
        _onSessionExpired();
        return handler.next(err);
      }
      final options = err.requestOptions
        ..headers['Authorization'] = 'Bearer $token'
        ..extra[_retriedKey] = true;
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (retryError) {
      // The retried request's own onError already handled a second 401.
      handler.next(retryError);
    } catch (_) {
      // Firebase could not refresh the token (revoked, user deleted...).
      _onSessionExpired();
      handler.next(err);
    }
  }
}
