import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/responsive/responsive.dart';
import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/empty_state.dart';
import '../../../../../core/widgets/error_retry.dart';
import '../../../../../core/widgets/refreshable_scroll.dart';
import '../../add/add_expense_flow.dart';
import '../home_cubit.dart';
import '../home_state.dart';
import '../widgets/home_header.dart';
import '../widgets/home_loaded_view.dart';
import '../widgets/home_skeleton.dart';

/// Tab 1: this month's total and budget, insights, the daily chart, the
/// category donut and recent expenses.
/// The + button lives in the shell (see AppShell).
///
/// This file only picks what to show for each [HomeState]; the pieces live
/// in `../widgets/`.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // The greeting stays put while the content below scrolls.
            _PageWidth(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  context.pagePadding,
                  Gap.m,
                  context.pagePadding,
                  Gap.s,
                ),
                child: const HomeHeader(),
              ),
            ),
            Expanded(
              child: BlocBuilder<HomeCubit, HomeState>(
                builder: (context, state) => AnimatedSwitcher(
                  duration: Motion.medium,
                  child: _body(context, state),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, HomeState state) {
    final cubit = context.read<HomeCubit>();
    return switch (state) {
      HomeLoading() => const _PageWidth(child: HomeSkeleton()),
      HomeFailure(:final message) => ErrorRetry(
        message: message,
        onRetry: cubit.load,
      ),
      HomeEmpty() => RefreshableScroll(
        onRefresh: cubit.refresh,
        child: EmptyState(
          title: Strings.homeEmptyTitle,
          message: Strings.homeEmpty,
          actionLabel: Strings.addFirstExpense,
          onAction: () => openAddExpenseFlow(context),
        ),
      ),
      HomeLoaded(:final summary, :final recent, :final budget) =>
        RefreshableScroll(
          onRefresh: cubit.refresh,
          child: _PageWidth(
            child: HomeLoadedView(
              summary: summary,
              recent: recent,
              budget: budget,
            ),
          ),
        ),
    };
  }
}

/// Caps the page width so header and content line up: one readable column
/// on phones and tablets, a wider two-column page on big screens.
class _PageWidth extends StatelessWidget {
  const _PageWidth({required this.child});

  /// Wide enough for two comfortable columns, narrow enough that a desktop
  /// window doesn't stretch the cards edge to edge.
  static const _expandedMaxWidth = 1200.0;

  final Widget child;

  @override
  Widget build(BuildContext context) => ResponsiveCenter(
    maxWidth: context.windowSize == WindowSize.expanded
        ? _expandedMaxWidth
        : Breakpoints.maxContentWidth,
    child: child,
  );
}
