import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The standard content card: card colour, rounded corners and one soft
/// shadow. Pass [onTap] to make the whole card tappable with a ripple.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Gap.m),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final radius = BorderRadius.circular(Corners.card);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.card(theme.brightness),
      ),
      // Material (not a plain Container) so ripples from InkWells inside the
      // card, e.g. expense rows, are drawn on the card and clipped to it.
      child: Material(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
