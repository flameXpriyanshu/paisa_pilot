/// Decides when the user has finished talking, from two signals: the words
/// the recognizer writes and how loud the microphone is.
///
/// Why not just the recognizer's own pause timer: it only counts time since
/// the last *new words*. Before the first word appears (the user takes a
/// breath, the recognizer warms up), and between bursts of Hindi partial
/// results, no new words arrive even though the user is talking, so a short
/// timer cut people off mid-sentence. Here, sound above [speechLevel] also
/// counts as "still talking", so listening only ends after real quiet.
class SpeechEndpointer {
  SpeechEndpointer({
    this.endSilence = const Duration(milliseconds: 1500),
    this.wordsOnlySilence = const Duration(milliseconds: 2500),
    this.startTimeout = const Duration(seconds: 6),
    this.speechLevel = 0.35,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now {
    _startedAt = _now();
  }

  /// Quiet (no loud sound, no new words) this long after speaking = done.
  final Duration endSilence;

  /// The same, for phones that never report a microphone level: words
  /// arrive in bursts, so wait a little longer between them.
  final Duration wordsOnlySilence;

  /// How long to wait for the first word before giving up.
  final Duration startTimeout;

  /// Microphone level (0-1, see normalizeSoundLevel) that counts as
  /// speech. Android reports about 0-0.2 for a quiet room and 0.4-1 for a
  /// voice; background noise in between is treated as quiet.
  final double speechLevel;

  final DateTime Function() _now;
  late final DateTime _startedAt;
  DateTime? _lastWordsAt;
  DateTime? _lastVoiceAt;
  String _words = '';
  bool _hasLevels = false;

  /// The recognizer's text so far. Only a change counts as new speech.
  void onWords(String text) {
    final words = text.trim();
    if (words.isEmpty || words == _words) return;
    _words = words;
    _lastWordsAt = _now();
  }

  /// A microphone level between 0 and 1.
  void onLevel(double level) {
    _hasLevels = true;
    if (level >= speechLevel) _lastVoiceAt = _now();
  }

  /// True once the user has clearly stopped talking.
  bool get shouldStop {
    final now = _now();
    final lastWords = _lastWordsAt;
    final lastVoice = _lastVoiceAt;
    if (lastWords == null) {
      // Nothing understood yet: wait for them to start, but not while
      // they're making sound (the first words may just be slow to come).
      final quietSince = lastVoice ?? _startedAt;
      return now.difference(_startedAt) >= startTimeout &&
          now.difference(quietSince) >= endSilence;
    }
    if (!_hasLevels) return now.difference(lastWords) >= wordsOnlySilence;
    final lastActivity = lastVoice != null && lastVoice.isAfter(lastWords)
        ? lastVoice
        : lastWords;
    return now.difference(lastActivity) >= endSilence;
  }
}
