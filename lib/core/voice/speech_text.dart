import '../strings.dart';

/// Pure text helpers for voice, kept apart from the plugins so they are
/// easy to unit test.

final _codeFence = RegExp(r'```[a-zA-Z]*');
final _link = RegExp(r'\[([^\]]+)\]\([^)]*\)');
final _heading = RegExp(r'^\s*#+\s*', multiLine: true);
final _bullet = RegExp(r'^\s*[-*+•]\s+', multiLine: true);
final _markSymbols = RegExp(r'[*_`#~|]');
final _spaces = RegExp(r'[ \t]+');
final _blankLines = RegExp(r'\n\s*\n+');

/// Removes markdown so the voice doesn't read out "asterisk" or "hash".
/// Answers come from an AI that likes **bold**, headings and bullet lists.
///
/// Bullets are only removed at the start of a line, so "-250" or "a - b"
/// inside a sentence stay as they are.
String speakableText(String markdown) {
  return markdown
      .replaceAll(_codeFence, ' ')
      .replaceAllMapped(_link, (match) => match[1]!)
      .replaceAll(_heading, '')
      .replaceAll(_bullet, '')
      .replaceAll(_markSymbols, '')
      .replaceAll(_spaces, ' ')
      .replaceAll(_blankLines, '\n')
      .split('\n')
      .map((line) => line.trim())
      .join('\n')
      .trim();
}

/// speech_to_text wants "hi_IN" where Settings stores "hi-IN".
String speechLocaleId(String languageTag) => languageTag.replaceAll('-', '_');

/// Picks the recognizer locale for [languageTag] from the ids the phone
/// reports: the exact one, else any region of the same language (a phone
/// may only list "hi"), else null, which means "use the phone's default".
///
/// An empty list means the engine didn't say, so we just try the wanted one.
String? pickSpeechLocale(String languageTag, Iterable<String> available) {
  final wanted = speechLocaleId(languageTag);
  if (available.isEmpty) return wanted;
  String normal(String id) => speechLocaleId(id).toLowerCase();
  String language(String id) => normal(id).split('_').first;

  for (final id in available) {
    if (normal(id) == wanted.toLowerCase()) return id;
  }
  for (final id in available) {
    if (language(id) == language(wanted)) return id;
  }
  return null;
}

/// Android reports the mic level as roughly -2 dB (silence) to 10 dB
/// (loud speech); iOS reports a wider decibel range. Maps both onto 0-1 so
/// the listening orb grows with the voice on either platform.
double normalizeSoundLevel(double level) {
  if (level.isNaN) return 0;
  // iOS: about -50 (quiet room) to 0 (shouting).
  if (level < -10) return ((level + 50) / 50).clamp(0.0, 1.0);
  return ((level + 2) / 12).clamp(0.0, 1.0);
}

/// Google's Android voices are named like "hi-in-x-hid-local": the letters
/// after "-x-" name the speaker, and nothing in the voice says whether it
/// is a man or a woman. These are the male ones, found by measuring each
/// voice's median pitch on a phone (male 140-157 Hz, female 166-296 Hz).
/// Google's default voice is female, so female needs no list.
const googleMaleVoices = {
  'hid', // Hindi (India)
  'end', // English (India)
  'iol', 'iom', 'tpd', // English (US)
};

final _googleVoiceCode = RegExp(r'-x-([a-z]+)-(?:local|network)$');

/// "female", "male" or null (unknown) for one `getVoices` entry. iOS gives
/// a `gender` field, some Android engines put the word in the name, and
/// Google's male voices are listed in [googleMaleVoices].
String? ttsVoiceGender(Map<Object?, Object?> voice) {
  final field = voice['gender']?.toString().toLowerCase();
  if (field == 'female' || field == 'male') return field;
  final name = voice['name']?.toString().toLowerCase() ?? '';
  // "female" contains "male", so check it first.
  if (name.contains('female')) return 'female';
  if (name.contains('male')) return 'male';
  final code = _googleVoiceCode.firstMatch(name)?.group(1);
  return googleMaleVoices.contains(code) ? 'male' : null;
}

/// Best-effort choice of a text-to-speech voice for [languageTag] and
/// [gender] ("female" or "male") from flutter_tts's `getVoices` list.
///
/// Skips voices the phone hasn't downloaded, and prefers one that lives on
/// the phone over one that needs internet, so the voice also works
/// offline. Returns null when no voice of that gender is known; then the
/// engine's default voice stays (Google's default is female, which is why
/// female is the app's default) and [ttsPitch] makes up for it.
Map<String, String>? pickTtsVoice(
  Iterable<Object?> voices,
  String languageTag,
  String gender,
) {
  final wanted = speechLocaleId(languageTag).toLowerCase();
  Map<String, String>? online;
  for (final voice in voices) {
    if (voice is! Map) continue;
    final locale = voice['locale']?.toString() ?? '';
    if (speechLocaleId(locale).toLowerCase() != wanted) continue;
    if (ttsVoiceGender(voice) != gender) continue;
    if ('${voice['features']}'.contains('notInstalled')) continue;
    final choice = {'name': voice['name'].toString(), 'locale': locale};
    if (voice['network_required']?.toString() != '1') return choice;
    online ??= choice;
  }
  return online;
}

/// Speaking pitch: normal, except when a male voice was asked for and the
/// phone has none. Then the (female) default voice speaks lower, so it at
/// least sounds like a man and matches "सकता हूँ".
double ttsPitch(String gender, {required bool voiceFound}) =>
    gender == 'male' && !voiceFound ? 0.7 : 1.0;

/// Turns a speech_to_text error code (e.g. "error_no_match") into words a
/// user understands. Codes are listed in the plugin's SpeechErrorListener.
String friendlySpeechError(String code) {
  if (code.contains('no_match') || code.contains('speech_timeout')) {
    return Strings.voiceNoMatch;
  }
  if (code.contains('permission')) return Strings.voiceUnavailable;
  if (code.contains('network') || code.contains('server')) {
    return Strings.voiceNeedsInternet;
  }
  if (code.contains('language')) return Strings.voiceLanguageMissing;
  return Strings.voiceFailed;
}
