import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';

/// Fades its child in while it rises a few pixels, starting a little later
/// for each [index]. Sections appearing one after another read as a
/// composed page instead of a block popping in.
///
/// Runs once, when the section first appears; a refresh doesn't replay it.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.index, required this.child});

  /// 0 for the first section, 1 for the next, …
  final int index;
  final Widget child;

  static const _step = 70;
  static const _length = 350;

  @override
  Widget build(BuildContext context) {
    final delay = _step * index;
    final total = delay + _length;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      // The delay is the flat start of the interval.
      curve: Interval(delay / total, 1, curve: Motion.curve),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * Gap.m),
          child: child,
        ),
      ),
    );
  }
}
