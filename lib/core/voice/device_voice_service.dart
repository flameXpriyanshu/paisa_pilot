import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../features/settings/data/settings_repository.dart';
import '../strings.dart';
import '../widgets/app_snack_bar.dart';
import 'speech_endpointer.dart';
import 'speech_text.dart';
import 'voice_service.dart';

/// [VoiceService] on the phone's own engines: the system speech recognizer
/// (Google voice typing on Android) and the system text-to-speech voice.
///
/// The interface has no error channel and voice is used from many screens,
/// so this class reports problems itself with the app-wide snackbar and
/// never throws: a phone without a speech engine must not crash a screen.
class DeviceVoiceService implements VoiceService {
  DeviceVoiceService(this._settings, {SpeechToText? speech, FlutterTts? tts})
    : _speech = speech ?? SpeechToText(),
      _tts = tts ?? FlutterTts();

  final SettingsRepository _settings;
  final SpeechToText _speech;
  final FlutterTts _tts;

  // --- Speech to text ------------------------------------------------------

  bool _listening = false;
  bool _heardFinal = false;
  void Function(String text, bool isFinal)? _onResult;
  void Function()? _onDone;

  /// Recognizer locale per language tag. Asking the phone is slow, and the
  /// answer doesn't change while the app runs.
  final _speechLocales = <String, String?>{};

  @override
  bool get isListening => _listening;

  @override
  Future<bool> initSpeech() async {
    try {
      // Safe to call every time: after a success the plugin returns at once,
      // after a "no" it asks for the microphone again.
      return await _speech.initialize(onStatus: _onStatus, onError: _onError);
    } catch (error) {
      debugPrint('Speech init failed: $error');
      return false;
    }
  }

  @override
  Future<void> startListening({
    required void Function(String text, bool isFinal) onResult,
    void Function()? onDone,
    void Function(double level)? onSoundLevel,
    String? locale,
  }) async {
    await stopSpeaking(); // the mic would hear the app's own voice
    _endSession(); // another field that was listening goes back to idle
    if (!await initSpeech()) {
      showAppSnackBar(Strings.voiceUnavailable);
      onDone?.call();
      return;
    }
    _onResult = onResult;
    _onDone = onDone;
    _heardFinal = false;
    _listening = true;
    final endpointer = SpeechEndpointer();
    try {
      final localeId = await _speechLocale(locale ?? _settings.voiceLocale);
      await _speech.listen(
        onResult: (result) {
          if (result.finalResult) _heardFinal = true;
          endpointer.onWords(result.recognizedWords);
          _onResult?.call(result.recognizedWords, result.finalResult);
        },
        // Always listened to: the endpointer needs the level even when the
        // screen has no orb to animate.
        onSoundLevelChange: (level) {
          if (!_listening) return;
          final normalized = normalizeSoundLevel(level);
          endpointer.onLevel(normalized);
          onSoundLevel?.call(normalized);
        },
        listenOptions: SpeechListenOptions(
          // Dictation expects whole sentences ("aaj auto mein 250 diye"),
          // not one-word commands.
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: true,
          // Only a safety net. This timer (and Android's own silence limit,
          // which the plugin sets from it) counts time since the last NEW
          // words, so a short value cut people off before their first word
          // or between bursts of Hindi results. The endpointer below ends
          // listening ~1.5 s after the user really goes quiet.
          pauseFor: const Duration(seconds: 5),
          listenFor: const Duration(seconds: 30),
          localeId: localeId,
        ),
      );
      _watchForEnd(endpointer);
    } catch (error) {
      debugPrint('Listen failed: $error');
      _endSession();
      showAppSnackBar(Strings.voiceFailed);
    }
  }

  /// Checks a few times a second whether the user has finished talking, and
  /// then stops the recognizer, which sends its final text.
  Timer? _endWatch;

  void _watchForEnd(SpeechEndpointer endpointer) {
    _endWatch?.cancel();
    _endWatch = Timer.periodic(const Duration(milliseconds: 150), (timer) {
      if (!_listening) {
        timer.cancel();
      } else if (endpointer.shouldStop) {
        timer.cancel();
        unawaited(stopListening());
      }
    });
  }

  @override
  Future<void> stopListening() async {
    _endWatch?.cancel();
    if (!_listening) return;
    // The callbacks stay set: the final result arrives after stop().
    _listening = false;
    try {
      await _speech.stop();
    } catch (error) {
      debugPrint('Stop listening failed: $error');
      _endSession();
    }
  }

  void _onStatus(String status) {
    if (status == SpeechToText.notListeningStatus) _listening = false;
    if (status == SpeechToText.doneStatus) _endSession();
  }

  void _onError(SpeechRecognitionError error) {
    debugPrint('Speech error: ${error.errorMsg}');
    // Some phones send "no match" right after a good result; only a
    // session that produced nothing deserves a message.
    final failed = _onResult != null && !_heardFinal;
    _endSession();
    if (failed) showAppSnackBar(friendlySpeechError(error.errorMsg));
  }

  /// Tells the listening field it is over, exactly once per session.
  void _endSession() {
    final onDone = _onDone;
    _endWatch?.cancel();
    _listening = false;
    _onResult = null;
    _onDone = null;
    onDone?.call();
  }

  /// The phone's id for [languageTag], or null for the phone's default
  /// language when it can't recognise that one (e.g. no Hindi installed).
  Future<String?> _speechLocale(String languageTag) async {
    if (_speechLocales.containsKey(languageTag)) {
      return _speechLocales[languageTag];
    }
    try {
      final locales = await _speech.locales();
      return _speechLocales[languageTag] = pickSpeechLocale(
        languageTag,
        locales.map((locale) => locale.localeId),
      );
    } catch (error) {
      debugPrint('Speech locales failed: $error');
      return speechLocaleId(languageTag);
    }
  }

  // --- Text to speech ------------------------------------------------------

  Future<void>? _ttsSetUp;

  /// language/gender the engine is set up for.
  String? _ttsVoiceKey;
  Completer<void>? _speaking;

  @override
  Future<void> speak(String text, {String? locale}) async {
    final words = speakableText(text);
    if (words.isEmpty) return;
    await stopListening(); // don't type out the app's own voice
    await stopSpeaking();
    final done = _speaking = Completer<void>();
    try {
      await (_ttsSetUp ??= _setUpTts());
      await _useLanguage(locale ?? _settings.voiceLocale);
      // On Android speak()'s future never completes after stop() or an
      // error, so the handlers in _setUpTts end the wait too.
      unawaited(
        _tts
            .speak(words)
            .then(
              (_) => _finishSpeaking(done),
              onError: (Object error) => _speakFailed(error, done),
            ),
      );
    } catch (error) {
      _ttsSetUp = null; // set up again next time
      _speakFailed(error, done);
    }
    return done.future;
  }

  @override
  Future<void> stopSpeaking() async {
    final speaking = _speaking;
    if (speaking == null) return;
    _finishSpeaking(speaking);
    try {
      await _tts.stop();
    } catch (error) {
      debugPrint('Stop speaking failed: $error');
    }
  }

  Future<void> _setUpTts() async {
    await _tts.awaitSpeakCompletion(true);
    await _tts.setSpeechRate(0.5); // calm and clear, not robotic-fast
    await _tts.setPitch(1.0);
    // No cancel handler: stopSpeaking() already ends the wait, and the
    // late "cancelled" event would end the *next* answer's wait instead.
    _tts
      ..setCompletionHandler(_finishCurrent)
      ..setErrorHandler((message) {
        final speaking = _speaking;
        if (speaking != null) _speakFailed(message, speaking);
      });
  }

  /// Hindi when the phone has that voice, else English (India), which
  /// almost every phone has. Still reads Hindi text, just with an accent.
  ///
  /// Then a voice of the gender chosen in Settings, so the voice matches
  /// the Hindi grammar ("सकती हूँ" is said by a woman). See [pickTtsVoice]
  /// and [ttsPitch] for phones where no such voice is known.
  Future<void> _useLanguage(String languageTag) async {
    final gender = _settings.voiceGender;
    final key = '$languageTag/$gender';
    if (key == _ttsVoiceKey) return;
    final available = await _tts.isLanguageAvailable(languageTag) == true;
    final language = available ? languageTag : SettingsRepository.english;
    // Setting the language also resets the engine to its default voice.
    await _tts.setLanguage(language);
    var voiceFound = false;
    try {
      final voices = await _tts.getVoices;
      final voice = voices is Iterable
          ? pickTtsVoice(voices.cast<Object?>(), language, gender)
          : null;
      // Android answers 1 when it switched to that voice.
      if (voice != null) voiceFound = await _tts.setVoice(voice) == 1;
    } catch (error) {
      debugPrint('Picking a voice failed: $error');
    }
    await _tts.setPitch(ttsPitch(gender, voiceFound: voiceFound));
    _ttsVoiceKey = key;
  }

  void _speakFailed(Object? error, Completer<void> done) {
    debugPrint('Speaking failed: $error');
    if (!identical(_speaking, done)) return; // a newer answer is playing
    _finishSpeaking(done);
    showAppSnackBar(Strings.voiceSpeakFailed);
  }

  void _finishCurrent() {
    final speaking = _speaking;
    if (speaking != null) _finishSpeaking(speaking);
  }

  void _finishSpeaking(Completer<void> done) {
    if (identical(_speaking, done)) _speaking = null;
    if (!done.isCompleted) done.complete();
  }
}
