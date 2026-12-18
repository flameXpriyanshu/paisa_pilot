import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/expense_category.dart';
import '../../../../core/network/api_failure.dart';
import '../../data/expense.dart';
import '../../data/expense_repository.dart';
import 'transactions_state.dart';

/// List, search, filter, paginate and delete-with-undo.
class TransactionsCubit extends Cubit<TransactionsState> {
  TransactionsCubit(
    this._repository, {
    this.searchDebounce = const Duration(milliseconds: 300),
    this.undoWindow = const Duration(seconds: 4),
  }) : super(const TransactionsState()) {
    _changes = _repository.changes.listen(_onExpenseChanged);
  }

  static const pageSize = 30;

  final ExpenseRepository _repository;

  /// Wait this long after the last keystroke before searching.
  final Duration searchDebounce;

  /// A swiped expense is only deleted on the server after this long, so
  /// Undo just puts it back in the list.
  final Duration undoWindow;

  late final StreamSubscription<ExpenseChange> _changes;
  Timer? _debounce;
  Timer? _deleteTimer;
  _PendingDelete? _pending;

  /// Increases on every [load]; a response for an older number is stale
  /// (e.g. slow results for "sw" arriving after results for "swiggy").
  int _generation = 0;

  /// First page for the current search and filter.
  /// [silent] keeps the current list on screen while it reloads.
  Future<void> load({bool silent = false}) async {
    final generation = ++_generation;
    if (!silent) {
      emit(
        state.copyWith(
          status: TransactionsStatus.loading,
          items: const [],
          hasMore: false,
          loadingMore: false,
          message: null,
        ),
      );
    }
    try {
      final page = await _repository.list(
        limit: pageSize,
        query: state.query,
        category: state.category,
      );
      if (isClosed || generation != _generation) return;
      emit(
        state.copyWith(
          status: TransactionsStatus.ready,
          items: _withoutPending(page.items),
          hasMore: page.hasMore,
          loadingMore: false,
          message: null,
        ),
      );
    } catch (error) {
      if (isClosed || generation != _generation) return;
      if (silent && state.status == TransactionsStatus.ready) return;
      emit(
        state.copyWith(
          status: TransactionsStatus.failure,
          message: ApiFailure.from(error).message,
        ),
      );
    }
  }

  /// Next 30, when the user scrolls near the end.
  Future<void> loadMore() async {
    if (state.status != TransactionsStatus.ready ||
        !state.hasMore ||
        state.loadingMore) {
      return;
    }
    final generation = _generation;
    emit(state.copyWith(loadingMore: true));
    try {
      // A swiped-but-not-yet-deleted expense is still on the server.
      final offset = state.items.length + (_pending == null ? 0 : 1);
      final page = await _repository.list(
        limit: pageSize,
        offset: offset,
        query: state.query,
        category: state.category,
      );
      if (isClosed || generation != _generation) return;
      final known = {for (final e in state.items) e.id};
      emit(
        state.copyWith(
          items: [
            ...state.items,
            ..._withoutPending(page.items).where((e) => !known.contains(e.id)),
          ],
          hasMore: page.hasMore,
          loadingMore: false,
        ),
      );
    } catch (_) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(loadingMore: false));
    }
  }

  /// Debounced: typing "swiggy" makes one request, not six.
  void search(String query) {
    _debounce?.cancel();
    _debounce = Timer(searchDebounce, () {
      if (isClosed) return;
      emit(state.copyWith(query: query.trim()));
      load();
    });
  }

  /// Voice "show Swiggy food transactions": sets the search and the filter
  /// together, with one load and no debounce. Null / empty clears them, so
  /// "show my transactions" shows everything.
  void showFiltered({ExpenseCategory? category, String query = ''}) {
    _debounce?.cancel();
    emit(state.copyWith(category: category, query: query.trim()));
    load();
  }

  void filterCategory(ExpenseCategory? category) {
    if (category == state.category) return;
    emit(state.copyWith(category: category));
    load();
  }

  /// Removes the expense from the list now; deletes it on the server when
  /// the undo window closes.
  void delete(String id) {
    final index = state.items.indexWhere((e) => e.id == id);
    if (index == -1) return;
    unawaited(_commitPending()); // only one pending delete at a time

    _pending = _PendingDelete(state.items[index], index);
    emit(state.copyWith(items: [...state.items]..removeAt(index)));
    _deleteTimer = Timer(undoWindow, _commitPending);
  }

  void undoDelete() {
    final pending = _pending;
    if (pending == null) return;
    _deleteTimer?.cancel();
    _pending = null;
    emit(state.copyWith(items: _reinsert(pending)));
  }

  /// After showing a one-off message, clear it.
  void clearMessage() => emit(state.copyWith(message: null));

  Future<void> _commitPending() async {
    final pending = _pending;
    if (pending == null) return;
    _pending = null;
    _deleteTimer?.cancel();
    try {
      await _repository.delete(pending.expense.id);
    } catch (error) {
      if (isClosed) return;
      // Couldn't delete: put it back and say so.
      emit(
        state.copyWith(
          items: _reinsert(pending),
          message: ApiFailure.from(error).message,
        ),
      );
    }
  }

  List<Expense> _reinsert(_PendingDelete pending) {
    if (state.items.any((e) => e.id == pending.expense.id)) return state.items;
    final index = math.min(pending.index, state.items.length);
    return [...state.items]..insert(index, pending.expense);
  }

  List<Expense> _withoutPending(List<Expense> items) {
    final pendingId = _pending?.expense.id;
    return pendingId == null
        ? items
        : items.where((e) => e.id != pendingId).toList();
  }

  /// Saves and edits elsewhere (Confirm, Undo on Home) refresh the list.
  void _onExpenseChanged(ExpenseChange change) {
    if (isClosed || state.status == TransactionsStatus.loading) return;
    if (change.type == ExpenseChangeType.deleted) {
      // Our own deletes are already gone from the list.
      if (state.items.any((e) => e.id == change.id)) {
        emit(
          state.copyWith(
            items: state.items.where((e) => e.id != change.id).toList(),
          ),
        );
      }
      return;
    }
    load(silent: true);
  }

  @override
  Future<void> close() async {
    _debounce?.cancel();
    _deleteTimer?.cancel();
    await _changes.cancel();
    // Leaving the screen closes the undo window: delete now.
    final pending = _pending;
    _pending = null;
    if (pending != null) {
      unawaited(_repository.delete(pending.expense.id).catchError((_) {}));
    }
    return super.close();
  }
}

class _PendingDelete {
  const _PendingDelete(this.expense, this.index);

  final Expense expense;
  final int index;
}
