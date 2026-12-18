import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/responsive/responsive.dart';
import '../../../../../core/router/route_requests.dart';
import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../core/widgets/empty_state.dart';
import '../../../../../core/widgets/error_retry.dart';
import '../transactions_cubit.dart';
import '../transactions_request.dart';
import '../transactions_state.dart';
import '../widgets/category_filter_bar.dart';
import '../widgets/day_group_list.dart';
import '../widgets/transactions_search_field.dart';
import '../widgets/transactions_skeleton.dart';

/// Tab 2: every expense, grouped by day, with search and a category filter.
///
/// Stateful only because it owns the scroll controller used for infinite
/// scroll; everything else comes from [TransactionsCubit].
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key, this.request});

  /// A filter from the voice assistant, applied once; null for a normal
  /// visit.
  final TransactionsRequest? request;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      // Load the next page a little before the user reaches the end.
      if (_scroll.position.extentAfter < 400) {
        context.read<TransactionsCubit>().loadMore();
      }
    });
    _apply(widget.request);
  }

  @override
  void didUpdateWidget(TransactionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The tab stays alive, so a second voice request arrives here.
    _apply(widget.request);
  }

  void _apply(TransactionsRequest? request) {
    if (request == null || !RouteRequests.consume(request.id)) return;
    context.read<TransactionsCubit>().showFiltered(
      category: request.category,
      query: request.query,
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final padding = context.pagePadding;
    return Scaffold(
      appBar: AppBar(title: Text(Strings.tabTransactions)),
      body: ResponsiveCenter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(padding, Gap.xs, padding, Gap.sm),
              child: const TransactionsSearchField(),
            ),
            const CategoryFilterBar(),
            const SizedBox(height: Gap.xs),
            Expanded(child: _Body(controller: _scroll)),
          ],
        ),
      ),
    );
  }
}

/// Picks skeleton, error, empty or the list from the cubit's status, and
/// shows the cubit's one-off messages (for example a failed delete).
class _Body extends StatelessWidget {
  const _Body({required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TransactionsCubit>();
    return BlocConsumer<TransactionsCubit, TransactionsState>(
      listenWhen: (previous, current) =>
          current.status == TransactionsStatus.ready &&
          current.message != null &&
          previous.message != current.message,
      listener: (context, state) {
        showAppSnackBar(state.message!);
        cubit.clearMessage();
      },
      builder: (context, state) => AnimatedSwitcher(
        duration: Motion.medium,
        child: switch (state.status) {
          TransactionsStatus.loading => const TransactionsSkeleton(),
          TransactionsStatus.failure => ErrorRetry(
            message: state.message ?? Strings.serverError,
            onRetry: cubit.load,
          ),
          TransactionsStatus.ready when state.items.isEmpty => EmptyState(
            message: state.query.isNotEmpty
                ? Strings.noResults(state.query)
                : Strings.transactionsEmpty,
            icon: state.isFiltered
                ? Icons.search_off_rounded
                : Icons.receipt_long_outlined,
          ),
          TransactionsStatus.ready => DayGroupList(
            state: state,
            controller: controller,
          ),
        },
      ),
    );
  }
}
