import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/core/voice/speech_text.dart';

void main() {
  group('speakableText', () {
    test('removes bold, headings, bullets and code marks', () {
      const answer =
          '## This month\n'
          '- **Food**: ₹1,200\n'
          '* Travel: `₹450`\n'
          '\n\n'
          'Total _spent_ ₹1,650.';
      expect(
        speakableText(answer),
        'This month\nFood: ₹1,200\nTravel: ₹450\nTotal spent ₹1,650.',
      );
    });

    test('keeps dashes inside a sentence and Hindi text', () {
      expect(
        speakableText('आज खर्च - ₹250, कल -₹50'),
        'आज खर्च - ₹250, कल -₹50',
      );
    });

    test('keeps a link\'s words, not its address', () {
      expect(
        speakableText('See [your budget](app://budget) now'),
        'See your budget now',
      );
    });

    test('is empty for only symbols', () {
      expect(speakableText('** __ ##'), isEmpty);
    });
  });

  group('speech locales', () {
    test('turns a language tag into a recognizer id', () {
      expect(speechLocaleId('hi-IN'), 'hi_IN');
    });

    test('picks the exact locale, then the same language', () {
      expect(pickSpeechLocale('hi-IN', ['en_US', 'hi_IN']), 'hi_IN');
      expect(pickSpeechLocale('hi-IN', ['en-US', 'hi']), 'hi');
    });

    test('falls back to the phone default when Hindi is missing', () {
      expect(pickSpeechLocale('hi-IN', ['en_US', 'en_IN']), isNull);
    });

    test('tries the wanted locale when the phone lists none', () {
      expect(pickSpeechLocale('hi-IN', const []), 'hi_IN');
    });
  });

  test('friendlySpeechError explains plugin codes', () {
    expect(friendlySpeechError('error_no_match'), Strings.voiceNoMatch);
    expect(friendlySpeechError('error_network'), Strings.voiceNeedsInternet);
    expect(friendlySpeechError('error_permission'), Strings.voiceUnavailable);
    expect(
      friendlySpeechError('error_language_unavailable'),
      Strings.voiceLanguageMissing,
    );
    expect(friendlySpeechError('error_busy'), Strings.voiceFailed);
  });

  group('normalizeSoundLevel', () {
    test('maps Android and iOS levels onto 0-1', () {
      expect(normalizeSoundLevel(-2), 0);
      expect(normalizeSoundLevel(10), 1);
      expect(normalizeSoundLevel(4), closeTo(0.5, 0.01));
      expect(normalizeSoundLevel(-50), 0);
      expect(normalizeSoundLevel(-25), closeTo(0.5, 0.01));
      expect(normalizeSoundLevel(double.nan), 0);
    });
  });

  group('pickTtsVoice', () {
    const voices = [
      {'name': 'hi-in-x-hia-local', 'locale': 'hi-IN'},
      {'name': 'Lekha', 'locale': 'hi-IN', 'gender': 'female'},
      {'name': 'Rishi', 'locale': 'hi-IN', 'gender': 'male'},
      {'name': 'en-in-male-1', 'locale': 'en-IN'},
    ];

    test('picks a voice of the wanted gender and language', () {
      expect(pickTtsVoice(voices, 'hi-IN', 'male'), {
        'name': 'Rishi',
        'locale': 'hi-IN',
      });
      expect(pickTtsVoice(voices, 'hi-IN', 'female')?['name'], 'Lekha');
      expect(pickTtsVoice(voices, 'en-IN', 'male')?['name'], 'en-in-male-1');
    });

    test('keeps the default voice when nothing says the gender', () {
      expect(pickTtsVoice(voices, 'en-IN', 'female'), isNull);
      expect(
        pickTtsVoice(
          const [
            {'name': 'hi-in-x-hia-local', 'locale': 'hi-IN'},
          ],
          'hi-IN',
          'female',
        ),
        isNull,
      );
      expect(pickTtsVoice(const ['junk', null], 'hi-IN', 'male'), isNull);
    });

    test('skips voices not downloaded and prefers ones on the phone', () {
      const choices = [
        {
          'name': 'hi-male-a',
          'locale': 'hi-IN',
          'network_required': '0',
          'features': 'notInstalled',
        },
        {'name': 'hi-male-b', 'locale': 'hi-IN', 'network_required': '1'},
        {'name': 'hi-male-c', 'locale': 'hi-IN', 'network_required': '0'},
      ];
      expect(pickTtsVoice(choices, 'hi-IN', 'male')?['name'], 'hi-male-c');
      // Only an online one left: still better than the wrong gender.
      expect(
        pickTtsVoice(choices.take(2), 'hi-IN', 'male')?['name'],
        'hi-male-b',
      );
    });
  });

  test("picks Google's male Hindi and English voices by their code", () {
    const google = [
      {'name': 'hi-in-x-hia-local', 'locale': 'hi-IN'},
      {'name': 'hi-in-x-hic-local', 'locale': 'hi-IN'},
      {
        'name': 'hi-in-x-hid-network',
        'locale': 'hi-IN',
        'network_required': '1',
      },
      {'name': 'hi-in-x-hid-local', 'locale': 'hi-IN'},
      {'name': 'en-in-x-ena-local', 'locale': 'en-IN'},
      {'name': 'en-in-x-end-local', 'locale': 'en-IN'},
    ];
    expect(pickTtsVoice(google, 'hi-IN', 'male')?['name'], 'hi-in-x-hid-local');
    expect(pickTtsVoice(google, 'en-IN', 'male')?['name'], 'en-in-x-end-local');
    // Female keeps Google's default voice, which is female.
    expect(pickTtsVoice(google, 'hi-IN', 'female'), isNull);
  });

  test('ttsPitch lowers the voice only when no male voice was found', () {
    expect(ttsPitch('male', voiceFound: false), lessThan(1));
    expect(ttsPitch('male', voiceFound: true), 1);
    expect(ttsPitch('female', voiceFound: false), 1);
    expect(ttsPitch('female', voiceFound: true), 1);
  });
}
