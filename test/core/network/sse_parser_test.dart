import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/network/sse_parser.dart';

/// Splits [text] into byte chunks of [size], like a slow network would.
Stream<List<int>> chunked(String text, int size) async* {
  final bytes = utf8.encode(text);
  for (var i = 0; i < bytes.length; i += size) {
    yield bytes.sublist(i, i + size > bytes.length ? bytes.length : i + size);
  }
}

void main() {
  const body =
      'event: status\ndata: {"text": "Checking your expenses…"}\n\n'
      ': keep-alive comment\n\n'
      'event: token\ndata: {"text": "You spent ₹4,750"}\n\n'
      'event: done\ndata: {}\n\n';

  const expected = [
    SseEvent('status', '{"text": "Checking your expenses…"}'),
    SseEvent('token', '{"text": "You spent ₹4,750"}'),
    SseEvent('done', '{}'),
  ];

  test('parses whole events', () async {
    expect(await parseSse(chunked(body, 4096)).toList(), expected);
  });

  test('handles lines and UTF-8 characters split across chunks', () async {
    // 1-byte chunks split "₹" (3 bytes) and "…" (3 bytes) apart.
    expect(await parseSse(chunked(body, 1)).toList(), expected);
  });

  test('joins multi-line data and handles CRLF', () async {
    final events = await parseSse(
      chunked('event: token\r\ndata: line 1\r\ndata: line 2\r\n\r\n', 3),
    ).toList();
    expect(events, [const SseEvent('token', 'line 1\nline 2')]);
  });

  test('emits a final event without a trailing blank line', () async {
    final events = await parseSse(chunked('event: done\ndata: {}', 5)).toList();
    expect(events, [const SseEvent('done', '{}')]);
  });
}
