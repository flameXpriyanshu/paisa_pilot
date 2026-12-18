import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/app_card.dart';
import '../../../../../core/widgets/section_header.dart';
import '../../../data/expense.dart';
import 'chart_legend_dot.dart';
import 'daily_bar_chart.dart';

/// "This month": the day-by-day bar chart in a card, with a two-item
/// legend explaining the highlighted bars.
class DailySpendSection extends StatelessWidget {
  const DailySpendSection({super.key, required this.summary});

  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: Strings.homeThisMonth),
        AppCard(
          padding: const EdgeInsets.fromLTRB(Gap.sm, Gap.m, Gap.sm, Gap.s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.xs),
                child: Wrap(
                  spacing: Gap.m,
                  runSpacing: Gap.xs,
                  children: [
                    ChartLegendDot(
                      color: primary,
                      label: Strings.homeHighestDay,
                    ),
                    ChartLegendDot(
                      color: primary.withValues(alpha: 0.65),
                      label: Strings.today,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Gap.m),
              DailyBarChart(
                daily: summary.daily,
                average: summary.dailyAverage,
                highest: summary.highestDay,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
