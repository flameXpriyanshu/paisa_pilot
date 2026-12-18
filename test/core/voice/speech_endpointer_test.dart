import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/voice/speech_endpointer.dart';

void main() {
  // A hand-moved clock, so every case is exact and instant.
  late DateTime now;
  late SpeechEndpointer endpointer;

  void wait(int ms) => now = now.add(Duration(milliseconds: ms));

  setUp(() {
    now = DateTime(2026, 12, 18, 10);
    endpointer = SpeechEndpointer(clock: () => now);
  });

  group('before the first word', () {
    test('waits through a slow start instead of stopping at 1.5 s', () {
      wait(3000);
      expect(endpointer.shouldStop, isFalse);
    });

    test('keeps listening while the user is making sound', () {
      for (var i = 0; i < 40; i++) {
        wait(200);
        endpointer.onLevel(0.6); // talking, recognizer hasn't caught up
      }
      expect(endpointer.shouldStop, isFalse); // 8 s in, still talking
    });

    test('gives up after 6 s of quiet with no words', () {
      endpointer.onLevel(0.1);
      wait(6000);
      expect(endpointer.shouldStop, isTrue);
    });
  });

  group('after words', () {
    test('does not cut off a speaker whose words arrive in bursts', () {
      endpointer.onLevel(0.7);
      endpointer.onWords('200 रुपये');
      // 2.5 s with no new words, but the mic still hears a voice.
      for (var i = 0; i < 5; i++) {
        wait(500);
        endpointer.onLevel(0.6);
      }
      expect(endpointer.shouldStop, isFalse);
      endpointer.onWords('200 रुपये दाल और तेल');
      expect(endpointer.shouldStop, isFalse);
    });

    test('stops about 1.5 s after the user really goes quiet', () {
      endpointer.onLevel(0.7);
      endpointer.onWords('show my transactions');
      wait(400);
      endpointer.onLevel(0.6); // last bit of voice
      wait(1000);
      endpointer.onLevel(0.1); // quiet
      expect(endpointer.shouldStop, isFalse);
      wait(600);
      expect(endpointer.shouldStop, isTrue);
    });

    test('background noise below the speech level counts as quiet', () {
      endpointer.onLevel(0.7);
      endpointer.onWords('dark mode');
      for (var i = 0; i < 8; i++) {
        wait(200);
        endpointer.onLevel(0.25);
      }
      expect(endpointer.shouldStop, isTrue);
    });

    test('the same text again is not new speech', () {
      endpointer.onLevel(0.1);
      endpointer.onWords('home');
      wait(1000);
      endpointer.onWords('home '); // repeated partial result
      wait(600);
      expect(endpointer.shouldStop, isTrue);
    });

    test('without mic levels, waits 2.5 s after the last words', () {
      endpointer.onWords('settings kholo');
      wait(2000);
      expect(endpointer.shouldStop, isFalse);
      wait(600);
      expect(endpointer.shouldStop, isTrue);
    });
  });
}
