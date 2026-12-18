import 'package:equatable/equatable.dart';

import '../../data/expense.dart';

sealed class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

/// First load: the screen shows a shimmer.
class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  const HomeLoaded({required this.summary, required this.recent, this.budget});

  final MonthSummary summary;

  /// The last 5 expenses.
  final List<Expense> recent;

  /// The monthly budget in rupees from Settings, or null when none is set.
  final double? budget;

  /// The same data with another budget (the user changed it in Settings).
  HomeLoaded withBudget(double? budget) =>
      HomeLoaded(summary: summary, recent: recent, budget: budget);

  @override
  List<Object?> get props => [summary, recent, budget];
}

/// The user has no expenses at all yet.
class HomeEmpty extends HomeState {
  const HomeEmpty();
}

class HomeFailure extends HomeState {
  const HomeFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
