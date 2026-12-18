import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/responsive/responsive.dart';
import '../../../../../core/theme/app_theme.dart';
import '../transactions_cubit.dart';
import '../transactions_state.dart';
import 'day_header.dart';
import 'dismissible_expense_tile.dart';

/// The expenses, one group per day, with pull-to-refresh and a spinner at
/// the end while the next page loads.
///
/// Each day is a [SliverMainAxisGroup] with a pinned header: the date sticks
/// to the top while you scroll through that day, then the next day's header
/// pushes it away (like the iOS Contacts list).
class DayGroupList extends StatelessWidget {
  const DayGroupList({
    super.key,
    required this.state,
    required this.controller,
  });

  final TransactionsState state;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TransactionsCubit>();
    final side = context.pagePadding;

    return RefreshIndicator(
      onRefresh: () => cubit.load(silent: true),
      child: CustomScrollView(
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          for (final group in state.days)
            SliverMainAxisGroup(
              slivers: [
                PinnedHeaderSliver(child: DayHeader(group: group)),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: side),
                  sliver: SliverList.separated(
                    itemCount: group.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Gap.xs),
                    itemBuilder: (context, index) =>
                        DismissibleExpenseTile(expense: group.items[index]),
                  ),
                ),
              ],
            ),
          if (state.loadingMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(Gap.m),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
          // Keeps the last row clear of the floating + button.
          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
    );
  }
}
