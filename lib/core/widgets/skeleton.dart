import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../theme/app_theme.dart';

/// Shimmer loading placeholders. A skeleton in the shape of the real
/// content feels faster than a spinner and avoids a layout jump on load.
///
/// Wrap a layout of [SkeletonBox] and [SkeletonTile] in one [Skeleton] so
/// the whole screen shimmers in sync.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return Shimmer.fromColors(
      baseColor: scheme.surfaceContainerHighest,
      highlightColor: context.theme.cardTheme.color ?? scheme.surface,
      child: child,
    );
  }
}

/// A grey rounded block standing in for text, a card or an image.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 16,
    this.radius = Corners.input,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      // Any opaque colour works: Shimmer paints over it.
      color: context.colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// Placeholder in the shape of an [ExpenseTile]: badge, two lines, amount.
class SkeletonTile extends StatelessWidget {
  const SkeletonTile({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: Gap.sm),
    child: Row(
      children: [
        SkeletonBox(width: 44, height: 44, radius: Corners.input + 2),
        SizedBox(width: Gap.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 140, height: 14),
              SizedBox(height: Gap.s),
              SkeletonBox(width: 90, height: 12),
            ],
          ),
        ),
        SkeletonBox(width: 64, height: 16),
      ],
    ),
  );
}
