/// Build-time settings, passed with `--dart-define`.
///
/// Example:
/// `flutter run --dart-define=API_BASE_URL=https://paisapilot-xyz.a.run.app`
abstract final class AppConfig {
  /// FastAPI server. The default is the phone's own `localhost:8000`, which
  /// reaches `localhost:8000` on your computer once you run
  /// `adb reverse tcp:8000 tcp:8000` (USB or wireless debugging, real phone
  /// or emulator). Run it again each time the phone reconnects.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  /// Google sign-in needs the *Web client ID* of your Firebase project:
  /// Firebase console → Authentication → Sign-in method → Google →
  /// Web SDK configuration → Web client ID. Paste it between the quotes of
  /// `defaultValue` below. It is not a secret: every Android app that uses
  /// Google sign-in ships its client ID. See docs/guide/04-google-sign-in.md.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '545653914239-6bdvfsmlkts38omrm3srfb82s03kge60.apps.googleusercontent.com', // ← paste your Web client ID here
  );
}
