import 'dart:async';

import 'package:paisa_pilot/core/voice/voice_service.dart';

/// A [VoiceService] without plugins. Tests drive the "recognizer" with
/// [hear] and finish speech with [finishSpeaking].
class FakeVoiceService implements VoiceService {
  /// Set to false to act like a phone with no speech engine or a denied mic.
  bool available = true;

  int startCount = 0;
  int stopListeningCount = 0;
  String? listenLocale;

  final spoken = <String>[];
  int stopSpeakingCount = 0;

  bool _listening = false;
  void Function(String text, bool isFinal)? _onResult;
  void Function()? _onDone;
  void Function(double level)? _onSoundLevel;
  Completer<void>? _speaking;

  @override
  Future<bool> initSpeech() async => available;

  @override
  bool get isListening => _listening;

  @override
  Future<void> startListening({
    required void Function(String text, bool isFinal) onResult,
    void Function()? onDone,
    void Function(double level)? onSoundLevel,
    String? locale,
  }) async {
    startCount++;
    _onSoundLevel = onSoundLevel;
    listenLocale = locale;
    _onResult = onResult;
    _onDone = onDone;
    _listening = true;
  }

  @override
  Future<void> stopListening() async {
    stopListeningCount++;
    _listening = false;
  }

  /// The microphone picked up sound at [level] (0-1).
  void soundLevel(double level) => _onSoundLevel?.call(level);

  /// The recognizer heard [text] so far; [isFinal] ends the session.
  void hear(String text, {bool isFinal = false}) {
    _onResult?.call(text, isFinal);
    if (isFinal) {
      final onDone = _onDone;
      _listening = false;
      _onResult = null;
      _onDone = null;
      onDone?.call();
    }
  }

  @override
  Future<void> speak(String text, {String? locale}) {
    spoken.add(text);
    final speaking = _speaking = Completer<void>();
    return speaking.future;
  }

  /// The voice reached the end of the text.
  void finishSpeaking() {
    final speaking = _speaking;
    if (speaking != null && !speaking.isCompleted) speaking.complete();
  }

  @override
  Future<void> stopSpeaking() async {
    stopSpeakingCount++;
    finishSpeaking();
  }
}
