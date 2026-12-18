import 'dart:async';

import 'package:flutter/foundation.dart';

/// Lets go_router re-run its redirect whenever a stream (here, AuthCubit's
/// states) emits. go_router only accepts a [Listenable], not a stream.
class StreamListenable extends ChangeNotifier {
  StreamListenable(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
