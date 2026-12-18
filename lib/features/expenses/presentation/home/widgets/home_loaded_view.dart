import 'package:flutter/material.dart';

import '../../../../../core/responsive/responsive.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../data/expense.dart';
import 'daily_spend_section.dart';
import 'fade_slide_in.dart';
import 'insight_tiles_row.dart';
import 'month_hero_card.dart';
import 'recent_expenses_section.dart';
import 'where_it_went_section.dart';

/// The Home content once data has loaded: hero (total + budget), three
/// insight tiles, the daily bar chart, the category donut and recent
/// expenses.
///
/// One column on phones and tablets. On wide screens the month's story
/// (hero, insights, chart) sits on the left and the breakdown (donut,
/// recent) on the right, so the whole month is visible without scrolling.
///
/// The charts need the day-by-day fields that newer servers send; with an
/// older server they are simply left out and the page still works.
class HomeLoadedView extends StatelessWidget {
  const HomeLoadedView({
    super.key,
    required this.summary,
    required this.recent,
    this.budget,
  });

  final MonthSummary summary;
  final List<Expense> recent;

  /// Rupees, or null when no budget is set.
  final double? budget;

  @override
  Widget build(BuildContext context) {
    final side = context.pagePadding;
    final hasDaily = summary.daily.isNotEmpty;
    final hasCategories =
        summary.categories.isNotEmpty || summary.topCategories.isNotEmpty;

    final hero = MonthHeroCard(summary: summary, budget: budget);
    final insights = hasDaily ? InsightTilesRow(summary: summary) : null;
    final chart = hasDaily ? DailySpendSection(summary: summary) : null;
    final donut = hasCategories ? WhereItWentSection(summary: summary) : null;
    final recentSection = RecentExpensesSection(recent: recent);

    if (context.windowSize == WindowSize.expanded) {
      return Padding(
        padding: EdgeInsets.fromLTRB(side, Gap.s, side, Gap.xl),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: _Sections(
                firstIndex: 0,
                children: [hero, insights, chart],
              ),
            ),
            const SizedBox(width: Gap.l),
            Expanded(
              flex: 6,
              child: _Sections(firstIndex: 1, children: [donut, recentSection]),
            ),
          ],
        ),
      );
    }

    return Padding(
      // On phones the bottom padding keeps the last row clear of the
      // floating + button.
      padding: EdgeInsets.fromLTRB(
        side,
        Gap.s,
        side,
        context.isCompact ? 96 : Gap.xl,
      ),
      child: _Sections(
        firstIndex: 0,
        children: [hero, insights, chart, donut, recentSection],
      ),
    );
  }
}

/// Stacks the sections that are present, with even gaps, each fading in a
/// moment after the one above it.
class _Sections extends StatelessWidget {
  const _Sections({required this.firstIndex, required this.children});

  /// Lets the right-hand column start in step with the left one.
  final int firstIndex;

  /// Null entries are sections without data; they are skipped.
  final List<Widget?> children;

  @override
  Widget build(BuildContext context) {
    final present = children.nonNulls.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in present.indexed) ...[
          if (i > 0)
            // The tiles belong to the hero, so they sit a little closer.
            SizedBox(height: child is InsightTilesRow ? Gap.m : Gap.l),
          FadeSlideIn(index: firstIndex + i, child: child),
        ],
      ],
    );
  }
}
