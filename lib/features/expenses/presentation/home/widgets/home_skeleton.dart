import 'package:flutter/material.dart';

import '../../../../../core/responsive/responsive.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/skeleton.dart';
import '../../../../../core/widgets/slow_notice.dart';

/// Shimmering placeholders in the shape of the Home page, shown during the
/// first load: hero card, three insight tiles, the chart, then a few
/// expense rows. Matching the real layout avoids a jump when data lands.
/// A slow first load (the server waking up) adds a [SlowNotice] on top.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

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
    final side = context.pagePadding;
    return Skeleton(
      child: ListView(
        padding: EdgeInsets.fromLTRB(side, Gap.s, side, Gap.m),
        physics: const NeverScrollableScrollPhysics(),
        children: [
          const SkeletonBox(height: 216, radius: Corners.hero),
          const SizedBox(height: Gap.m),
          const Row(
            children: [
              Expanded(child: SkeletonBox(height: 112, radius: Corners.card)),
              SizedBox(width: Gap.sm),
              Expanded(child: SkeletonBox(height: 112, radius: Corners.card)),
              SizedBox(width: Gap.sm),
              Expanded(child: SkeletonBox(height: 112, radius: Corners.card)),
            ],
          ),
          const SizedBox(height: Gap.l),
          const SkeletonBox(width: 120, height: 20),
          const SizedBox(height: Gap.m),
          const SkeletonBox(height: 200, radius: Corners.card),
          const SizedBox(height: Gap.l),
          const SkeletonBox(width: 100, height: 20),
          const SizedBox(height: Gap.s),
          for (var i = 0; i < 3; i++) const SkeletonTile(),
        ],
      ),
    );
  }
}
