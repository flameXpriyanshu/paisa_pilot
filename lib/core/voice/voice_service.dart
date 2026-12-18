/// Voice in and out for the whole app: speech-to-text for any text field and
/// text-to-speech for answers. Screens depend on this interface, not on the
/// plugins, so widget tests can use a fake and the app still runs (without
/// a mic button) when the phone has no speech engine.
///
/// [locale] is a BCP-47 tag like "hi-IN" (Hindi, the default) or "en-IN".
/// When it is null, the user's choice from Settings is used.
abstract class VoiceService {
  /// True when the phone can turn speech into text (asks for the microphone
  /// permission the first time).
  Future<bool> initSpeech();

  bool get isListening;

  /// Listens until the user stops talking or [stopListening] is called.
  /// [onResult] gets the text so far; `isFinal` is true for the last call.
  /// [onSoundLevel] gets the microphone loudness from 0 (silence) to 1
  /// (loud), many times a second, for a visual that reacts to the voice.
  Future<void> startListening({
    required void Function(String text, bool isFinal) onResult,
    void Function()? onDone,
    void Function(double level)? onSoundLevel,
    String? locale,
  });

  Future<void> stopListening();

  /// Reads [text] aloud. Markdown symbols are removed first.
  Future<void> speak(String text, {String? locale});

  Future<void> stopSpeaking();
}
