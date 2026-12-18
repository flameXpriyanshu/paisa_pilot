import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/expenses/data/expense_repository.dart';
import 'package:paisa_pilot/features/expenses/presentation/transactions/transactions_cubit.dart';
import 'package:paisa_pilot/features/expenses/presentation/transactions/transactions_state.dart';

import '../helpers/fake_network.dart';

void main() {
  late FakeNetwork net;
  late TransactionsCubit cubit;

  setUp(() {
    net = FakeNetwork()
      ..responses['/expenses'] = pageJson([
        expenseJson(),
        expenseJson(id: 'e2', merchant: 'Uber'),
      ], hasMore: true);
    cubit = TransactionsCubit(
      ExpenseRepository(net.dio),
      searchDebounce: Duration.zero,
      undoWindow: const Duration(milliseconds: 10),
    );
  });

  tearDown(() async {
    Strings.language = 'en';
    await cubit.close();
  });

  test('first page offline: failure + offline message; retry loads', () async {
    net.online = false;
    await cubit.load();
    expect(cubit.state.status, TransactionsStatus.failure);
    expect(cubit.state.message, Strings.offline);

    net.online = true;
    await cubit.load();
    expect(cubit.state.status, TransactionsStatus.ready);
    expect(cubit.state.items, hasLength(2));
  });

  test('next page offline: the loaded items stay, no spinner', () async {
    await cubit.load();
    net.online = false;
    await cubit.loadMore();
    expect(cubit.state.status, TransactionsStatus.ready);
    expect(cubit.state.items, hasLength(2));
    expect(cubit.state.loadingMore, isFalse);
  });

  test('swipe-delete offline: the item comes back with a message', () async {
    await cubit.load();
    net.online = false;
    cubit.delete('e1');
    expect(cubit.state.items.map((e) => e.id), ['e2']);
    // The undo window closes, the delete fails, the item is put back.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(cubit.state.items.map((e) => e.id), ['e1', 'e2']);
    expect(cubit.state.message, Strings.offline);
  });

  test('swipe then Undo offline: nothing is sent, item is back', () async {
    await cubit.load();
    net.online = false;
    net.calls.clear();
    cubit
      ..delete('e1')
      ..undoDelete();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(cubit.state.items.map((e) => e.id), ['e1', 'e2']);
    expect(net.calls, isEmpty);
  });

  test('search offline in Hindi: Hindi message', () async {
    Strings.language = 'hi';
    await cubit.load();
    net.online = false;
    cubit.search('swiggy');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(cubit.state.status, TransactionsStatus.failure);
    expect(cubit.state.message, Strings.offline);
    expect(cubit.state.query, 'swiggy');
  });
}
