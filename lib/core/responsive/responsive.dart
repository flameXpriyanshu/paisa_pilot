import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Screen-size classes from the Material 3 guidelines:
/// compact = phones, medium = small tablets and phones in landscape,
/// expanded = tablets and desktops.
enum WindowSize { compact, medium, expanded }

abstract final class Breakpoints {
  static const medium = 600.0;
  static const expanded = 1024.0;

  /// Readable line length: content never stretches wider than this.
  static const maxContentWidth = 720.0;

  static WindowSize of(double width) => width >= expanded
      ? WindowSize.expanded
      : width >= medium
      ? WindowSize.medium
      : WindowSize.compact;
}

extension ResponsiveContext on BuildContext {
  WindowSize get windowSize => Breakpoints.of(MediaQuery.sizeOf(this).width);
  bool get isCompact => windowSize == WindowSize.compact;

  /// Side padding that grows on bigger screens.
  double get pagePadding => switch (windowSize) {
    WindowSize.compact => Gap.m,
    WindowSize.medium => Gap.l,
    WindowSize.expanded => Gap.xl,
  };
}

/// Centres its child and caps its width, so phone layouts stay readable on
/// tablets and in landscape instead of stretching edge to edge.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = Breakpoints.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}
