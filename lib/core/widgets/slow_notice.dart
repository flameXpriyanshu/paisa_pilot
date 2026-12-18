import 'dart:async';

import 'package:flutter/material.dart';

import '../strings.dart';
import '../theme/app_theme.dart';

/// "Taking a little longer: the server is waking up.", shown only if a wait
/// is still going after [after].
///
/// The server sleeps when nobody uses it, so the first request after a
/// break can take 5-10 seconds. Saying why keeps a loader from looking
/// frozen. Give it a new key to start the clock again.
class SlowNotice extends StatefulWidget {
  const SlowNotice({super.key, this.after = defaultDelay});

  static const defaultDelay = Duration(seconds: 6);

  final Duration after;

  @override
  State<SlowNotice> createState() => _SlowNoticeState();
}

class _SlowNoticeState extends State<SlowNotice> {
  Timer? _timer;
  var _shown = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.after, () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Motion.slow,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SizeTransition(sizeFactor: animation, child: child),
      ),
      child: _shown ? const _Pill() : const SizedBox.shrink(),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: Gap.s),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(Corners.pill),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.sm,
            vertical: Gap.s,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.hourglass_top_rounded,
                size: 16,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: Gap.s),
              Flexible(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    Strings.serverWakingUp,
                    style: context.text.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
