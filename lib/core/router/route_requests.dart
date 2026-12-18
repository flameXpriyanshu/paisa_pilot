/// One-shot requests carried in a URL, like "open Transactions filtered to
/// Food" or "open Ask and send this question".
///
/// Each request has a unique id (the `req` query parameter). A tab keeps
/// its last URL, so switching back to it rebuilds the screen with the same
/// parameters; the id makes sure the request runs only the first time, so
/// the question isn't asked twice and a filter the user has since changed
/// isn't forced back.
abstract final class RouteRequests {
  static const param = 'req';

  static int _counter = 0;
  static final _handled = <String>{};

  /// A new id for a request about to be sent.
  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_counter++}';

  /// True the first time [id] is seen; false for null or one already done.
  static bool consume(String? id) =>
      id != null && id.isNotEmpty && _handled.add(id);
}
