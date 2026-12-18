import 'package:flutter/material.dart';

import '../strings.dart';
import '../theme/app_theme.dart';

/// The app's root [ScaffoldMessenger]. Lets code show a snackbar after the
/// screen that triggered it has closed (e.g. "Saved ₹450 to Food · Undo"
/// after Confirm pops).
final rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Shows [message], optionally with an Undo action and a leading [icon]
/// (e.g. a check after saving). The snackbar stays for 4 seconds, matching
/// the delete-after-4-seconds rule.
void showAppSnackBar(String message, {VoidCallback? onUndo, IconData? icon}) {
  final messenger = rootMessengerKey.currentState;
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: _SnackContent(message: message, icon: icon),
        duration: const Duration(seconds: 4),
        action: onUndo == null
            ? null
            : SnackBarAction(label: Strings.undo, onPressed: onUndo),
      ),
    );
}

/// Icon + text, coloured to match the snackbar theme's text colour.
class _SnackContent extends StatelessWidget {
  const _SnackContent({required this.message, this.icon});

  final String message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final leading = icon;
    if (leading == null) return Text(message);
    final color = context.theme.snackBarTheme.contentTextStyle?.color;
    return Row(
      children: [
        Icon(leading, size: 20, color: color),
        const SizedBox(width: Gap.sm),
        Expanded(child: Text(message)),
      ],
    );
  }
}
