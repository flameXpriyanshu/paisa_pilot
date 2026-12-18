import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../../core/responsive/responsive.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/slow_notice.dart';

/// Grey placeholder rows with a moving shine while the first page loads.
///
/// A skeleton shaped like the real list feels faster than a spinner and the
/// layout doesn't jump when the data arrives. A slow load (the server
/// waking up) adds a [SlowNotice] on top.
class TransactionsSkeleton extends StatelessWidget {
  const TransactionsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        _Placeholders(),
        Positioned(
          left: Gap.m,
          right: Gap.m,
          bottom: Gap.l,
          child: Center(child: SlowNotice()),
        ),
      ],
    );
  }
}

class _Placeholders extends StatelessWidget {
  const _Placeholders();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Shimmer.fromColors(
      baseColor: colors.surfaceContainerHighest,
      highlightColor: colors.surfaceContainerLow,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(
          horizontal: context.pagePadding,
          vertical: Gap.m,
        ),
        children: const [
          _Bar(width: 96, height: 14),
          SizedBox(height: Gap.m),
          _RowSkeleton(),
          _RowSkeleton(),
          _RowSkeleton(),
          SizedBox(height: Gap.l),
          _Bar(width: 120, height: 14),
          SizedBox(height: Gap.m),
          _RowSkeleton(),
          _RowSkeleton(),
          _RowSkeleton(),
          _RowSkeleton(),
        ],
      ),
    );
  }
}

/// Icon circle, two text lines and an amount, like an ExpenseTile.
class _RowSkeleton extends StatelessWidget {
  const _RowSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: Gap.sm),
      child: Row(
        children: [
          _Bar(width: 44, height: 44, radius: Corners.pill),
          SizedBox(width: Gap.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Bar(width: 140, height: 14),
                SizedBox(height: Gap.s),
                _Bar(width: 90, height: 12),
              ],
            ),
          ),
          _Bar(width: 64, height: 16),
        ],
      ),
    );
  }
}

/// One rounded placeholder block. Shimmer paints over its colour.
class _Bar extends StatelessWidget {
  const _Bar({required this.width, required this.height, this.radius = 6});

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
