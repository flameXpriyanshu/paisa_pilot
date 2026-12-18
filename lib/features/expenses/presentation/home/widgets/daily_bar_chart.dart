import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/dates.dart';
import '../../../../../core/utils/money.dart';
import '../../../data/expense.dart';
import '../home_formats.dart';

/// One rounded bar per day of the month so far.
///
/// Deliberately quiet: no grid or y-axis, a few day numbers along the
/// bottom, a dashed line at the daily average. Only the biggest day is
/// drawn in full brand colour, and today's column is tinted, so the eye
/// goes straight to what matters. Touch a bar for "12 Dec · ₹450".
class DailyBarChart extends StatelessWidget {
  const DailyBarChart({
    super.key,
    required this.daily,
    required this.average,
    this.highest,
    this.height = 168,
  });

  final List<DailyTotal> daily;
  final double average;
  final DailyTotal? highest;
  final double height;

  /// Day numbers shown under the bars; 31 labels would be unreadable.
  static const _labelledDays = {1, 8, 15, 22, 29};

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.text;
    final today = dateOnly(DateTime.now());
    final todayIndex = daily.indexWhere((d) => d.date == today);
    final highestIndex = highest == null
        ? -1
        : daily.indexWhere((d) => d.date == highest!.date);
    final maxTotal = daily.fold(0.0, (m, d) => math.max(m, d.total));
    // Headroom above the tallest bar for the tooltip; 1 avoids a 0 range.
    final maxY = maxTotal <= 0 ? 1.0 : maxTotal * 1.2;

    final semantics = Strings.homeDailyChartLabel(
      formatRupees(average.roundToDouble()),
      highest == null
          ? ''
          : Strings.homeHighestOn(
              shortDate(highest!.date),
              formatRupees(highest!.total),
            ),
    );

    return Semantics(
      label: semantics,
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Bars about 60 % of their slot, never hairline-thin or fat.
              final slot = constraints.maxWidth / math.max(daily.length, 1);
              final barWidth = (slot * 0.6).clamp(3.0, 16.0);

              // The bars grow from the baseline when the chart appears.
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 700),
                curve: Motion.curve,
                builder: (context, t, _) => BarChart(
                  // Our tween drives the animation, so fl_chart's own
                  // implicit animation is switched off.
                  duration: Duration.zero,
                  BarChartData(
                    minY: 0,
                    maxY: maxY,
                    alignment: BarChartAlignment.spaceAround,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    barGroups: [
                      for (final (i, day) in daily.indexed)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: day.total * t,
                              width: barWidth,
                              color: i == highestIndex
                                  ? colors.primary
                                  : colors.primary.withValues(
                                      alpha: i == todayIndex ? 0.65 : 0.35,
                                    ),
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(barWidth / 2),
                              ),
                              // A faint full-height track behind every bar;
                              // today's is tinted so it stands out.
                              backDrawRodData: BackgroundBarChartRodData(
                                show: true,
                                toY: maxY,
                                color: i == todayIndex
                                    ? colors.primary.withValues(alpha: 0.12)
                                    : colors.onSurface.withValues(alpha: 0.04),
                              ),
                            ),
                          ],
                        ),
                    ],
                    extraLinesData: ExtraLinesData(
                      horizontalLines: [
                        if (average > 0)
                          HorizontalLine(
                            y: average,
                            color: colors.onSurfaceVariant.withValues(
                              alpha: 0.6,
                            ),
                            strokeWidth: 1,
                            dashArray: const [4, 4],
                            label: HorizontalLineLabel(
                              show: true,
                              alignment: Alignment.topLeft,
                              padding: const EdgeInsets.only(bottom: 2),
                              style: text.labelSmall,
                              labelResolver: (_) => Strings.homeAverageLine(
                                formatRupees(average.roundToDouble()),
                              ),
                            ),
                          ),
                      ],
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      topTitles: const AxisTitles(),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 22,
                          getTitlesWidget: (value, meta) => _dayLabel(
                            context,
                            value.toInt(),
                            todayIndex,
                            meta,
                          ),
                        ),
                      ),
                    ),
                    barTouchData: BarTouchData(
                      // Touching anywhere in a day's column counts, so even
                      // a tiny bar is easy to hit.
                      allowTouchBarBackDraw: true,
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => colors.inverseSurface,
                        tooltipBorderRadius: BorderRadius.circular(Gap.s),
                        tooltipPadding: const EdgeInsets.symmetric(
                          horizontal: Gap.sm,
                          vertical: Gap.s,
                        ),
                        tooltipMargin: Gap.s,
                        maxContentWidth: 160,
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          // Read the real total: rod.toY is mid-animation.
                          final day = daily[group.x];
                          return BarTooltipItem(
                            Strings.homeDayAmount(
                              shortDate(day.date),
                              formatRupees(day.total),
                            ),
                            (text.labelMedium ?? const TextStyle()).copyWith(
                              color: colors.onInverseSurface,
                              fontWeight: FontWeight.w600,
                              fontFeatures: AppTypography.tabularFigures,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Day number under a few bars. Today's number is always shown, in bold
  /// brand colour; a fixed label right next to it is skipped so the two
  /// never overlap.
  Widget _dayLabel(
    BuildContext context,
    int index,
    int todayIndex,
    TitleMeta meta,
  ) {
    if (index < 0 || index >= daily.length) return const SizedBox.shrink();
    final day = daily[index].date.day;
    final isToday = index == todayIndex;
    final nearToday = todayIndex >= 0 && (index - todayIndex).abs() < 3;
    if (!isToday && (!_labelledDays.contains(day) || nearToday)) {
      return const SizedBox.shrink();
    }
    final style = context.text.labelSmall;
    return SideTitleWidget(
      meta: meta,
      space: Gap.xs,
      child: Text(
        '$day',
        style: isToday
            ? style?.copyWith(
                color: context.colors.primary,
                fontWeight: FontWeight.w800,
              )
            : style,
      ),
    );
  }
}
