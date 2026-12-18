import 'package:flutter/material.dart';

/// Pull-to-refresh around content that may be shorter than the screen.
///
/// RefreshIndicator only works on something scrollable, so the content is
/// put in an always-scrollable view that is at least as tall as the screen
/// (that also keeps a centred empty state centred).
class RefreshableScroll extends StatelessWidget {
  const RefreshableScroll({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final RefreshCallback onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: child,
          ),
        ),
      ),
    );
  }
}
