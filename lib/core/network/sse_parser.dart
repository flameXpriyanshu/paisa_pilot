import 'dart:convert';

import 'package:equatable/equatable.dart';

/// One Server-Sent Event: `event: token` + `data: {"text": "Hi"}`.
class SseEvent extends Equatable {
  const SseEvent(this.event, this.data);

  final String event;
  final String data;

  @override
  List<Object?> get props => [event, data];
}

/// Turns a raw byte stream from the server into [SseEvent]s.
///
/// SSE is plain text: lines of `field: value`, and a blank line ends an
/// event. Network chunks can split a line (or even a UTF-8 character) in
/// two, so we decode and split into lines first, then group lines into
/// events.
Stream<SseEvent> parseSse(Stream<List<int>> bytes) async* {
  var eventName = 'message';
  final data = StringBuffer();
  var hasData = false;

  // `utf8.decoder.bind` (not `bytes.transform`) because Dio's stream is a
  // Stream<Uint8List>, which `transform(utf8.decoder)` rejects at runtime.
  final lines = const LineSplitter().bind(utf8.decoder.bind(bytes));

  await for (final line in lines) {
    if (line.isEmpty) {
      if (hasData) yield SseEvent(eventName, data.toString());
      eventName = 'message';
      data.clear();
      hasData = false;
      continue;
    }
    if (line.startsWith(':')) continue; // comment / keep-alive

    final colon = line.indexOf(':');
    final field = colon == -1 ? line : line.substring(0, colon);
    var value = colon == -1 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) value = value.substring(1);

    switch (field) {
      case 'event':
        eventName = value;
      case 'data':
        if (hasData) data.write('\n');
        data.write(value);
        hasData = true;
    }
  }
  // A final event without a trailing blank line still counts.
  if (hasData) yield SseEvent(eventName, data.toString());
}
