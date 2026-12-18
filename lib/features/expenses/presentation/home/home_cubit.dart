import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_failure.dart';
import '../../../settings/data/settings_repository.dart';
import '../../data/expense.dart';
import '../../data/expense_repository.dart';
import 'home_state.dart';

/// "This month at a glance". One [load] and a [refresh].
///
/// Also follows the monthly budget from Settings, so the hero card's
/// budget ring updates the moment the user saves a new budget.
class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._repository, this._settings, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(const HomeLoading()) {
    // Any add, edit or delete elsewhere changes the totals.
    _changes = _repository.changes.listen((_) => refresh());
    // The settings stream fires for every setting (theme, voice, …); only a
    // different budget needs a new state.
    _settingsChanges = _settings.changes.listen((_) => _budgetChanged());
  }

  final ExpenseRepository _repository;
  final SettingsRepository _settings;
  final DateTime Function() _clock;
  late final StreamSubscription<ExpenseChange> _changes;
  late final StreamSubscription<void> _settingsChanges;

  /// Shows the shimmer, then the data (or an error with Retry).
  Future<void> load() async {
    emit(const HomeLoading());
    await _fetch(showErrors: true);
  }

  /// Pull-to-refresh and background refresh: keeps the current content on
  /// screen until new data arrives. A failed refresh keeps the old data.
  Future<void> refresh() => _fetch(showErrors: state is! HomeLoaded);

  Future<void> _fetch({required bool showErrors}) async {
    final now = _clock();
    try {
      // Both requests run at the same time.
      final results = await Future.wait([
        _repository.summary(DateTime(now.year, now.month)),
        _repository.list(limit: 5),
      ]);
      if (isClosed) return;
      final summary = results[0] as MonthSummary;
      final recent = (results[1] as ExpensePage).items;
      emit(
        recent.isEmpty
            ? const HomeEmpty()
            : HomeLoaded(
                summary: summary,
                recent: recent,
                budget: _settings.monthlyBudget,
              ),
      );
    } catch (error) {
      if (isClosed || !showErrors) return;
      emit(HomeFailure(ApiFailure.from(error).message));
    }
  }

  void _budgetChanged() {
    final current = state;
    if (isClosed || current is! HomeLoaded) return;
    // emit() ignores a state equal to the current one, so a theme change
    // (same budget) doesn't rebuild the screen.
    emit(current.withBudget(_settings.monthlyBudget));
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    await _settingsChanges.cancel();
    return super.close();
  }
}
