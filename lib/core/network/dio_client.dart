import 'package:dio/dio.dart';

import 'auth_interceptor.dart';

/// Returns the app's language code ("en" or "hi").
typedef LanguageProvider = String Function();

/// Returns the assistant's voice gender ("female" or "male").
typedef VoiceGenderProvider = String Function();

/// Builds the one [Dio] instance the app uses to talk to FastAPI.
///
/// [languageProvider] is read on every request (not once here), so
/// switching the language in Settings changes the very next AI answer.
/// Without one, the server's default (English) applies.
Dio createDio({
  required String baseUrl,
  required TokenProvider tokenProvider,
  required void Function() onSessionExpired,
  LanguageProvider? languageProvider,
  VoiceGenderProvider? voiceGenderProvider,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    ),
  );
  dio.interceptors
    ..add(
      LanguageInterceptor(
        languageProvider ?? () => 'en',
        voiceGenderProvider ?? () => 'female',
      ),
    )
    ..add(
      AuthInterceptor(
        dio: dio,
        tokenProvider: tokenProvider,
        onSessionExpired: onSessionExpired,
      ),
    );
  return dio;
}

/// Adds `X-App-Language` and `X-Voice-Gender` to every request (docs/API.md,
/// Conventions): the AI writes `/extract` notes and chat answers in that
/// language, and in Hindi speaks as a woman or a man to match the voice.
class LanguageInterceptor extends Interceptor {
  LanguageInterceptor(this._language, [VoiceGenderProvider? gender])
    : _gender = gender ?? (() => 'female');

  static const header = 'X-App-Language';
  static const genderHeader = 'X-Voice-Gender';

  final LanguageProvider _language;
  final VoiceGenderProvider _gender;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers[header] = _language();
    options.headers[genderHeader] = _gender();
    handler.next(options);
  }
}
