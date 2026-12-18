import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/core/models/payment_mode.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/expenses/data/expense_repository.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/add_expense_cubit.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/add_expense_state.dart';
import 'package:paisa_pilot/features/expenses/presentation/add/expense_form_validator.dart';

import '../helpers/fake_network.dart';
import '../helpers/fixtures.dart';

void main() {
  late FakeNetwork net;
  late AddExpenseCubit cubit;

  setUp(() {
    net = FakeNetwork()..responses['POST /expenses'] = expenseJson();
    cubit = AddExpenseCubit(
      ExpenseRepository(net.dio),
      MockReceiptTextReader(),
      clock: fixedClock,
    );
  });

  tearDown(() async {
    Strings.language = 'en';
    await cubit.close();
  });

  /// A complete manual form, as the user would type it.
  void fillForm() {
    cubit
      ..startManual()
      ..updateAmount('450')
      ..updateMerchant('Swiggy')
      ..updateCategory(ExpenseCategory.food)
      ..updatePaymentMode(PaymentMode.upi);
  }

  test('/extract offline: the sheet stays with the typed text and the '
      'offline message; Enter manually still opens the form', () async {
    net.online = false;
    await cubit.extractFromText('450 swiggy');
    expect(cubit.state.status, AddExpenseStatus.failure);
    expect(cubit.state.message, Strings.offline);
    expect(cubit.state.typedText, '450 swiggy');

    cubit.startManual();
    expect(cubit.state.status, AddExpenseStatus.ready);
  });

  test('/extract server error (500): Confirm opens empty to type', () async {
    net.statusFor['/extract'] = 500;
    await cubit.extractFromText('450 swiggy');
    expect(cubit.state.status, AddExpenseStatus.ready);
    expect(cubit.state.amountText, '');
  });

  test('Save offline: error shown, values kept, Save works again', () async {
    fillForm();
    net.online = false;
    await cubit.save();
    expect(cubit.state.status, AddExpenseStatus.failure);
    expect(cubit.state.message, Strings.offline);
    expect(cubit.state.amountText, '450');
    expect(cubit.state.merchant, 'Swiggy');

    net.online = true;
    await cubit.save();
    expect(cubit.state.status, AddExpenseStatus.saved);
  });

  test('Save offline in Hindi: Hindi message', () async {
    Strings.language = 'hi';
    fillForm();
    net.online = false;
    await cubit.save();
    expect(cubit.state.message, Strings.offline);
    expect(cubit.state.message, isNot(contains('offline')));
  });

  test('422 from the server: the error sits on the right field', () async {
    fillForm();
    net
      ..statusFor['POST /expenses'] = 422
      ..errorBodies['POST /expenses'] = {
        'error': {
          'code': 'validation',
          'message': 'Merchant is too long',
          'field': 'merchant',
        },
      };
    await cubit.save();
    expect(cubit.state.status, AddExpenseStatus.ready);
    expect(cubit.state.errors, {ExpenseField.merchant: 'Merchant is too long'});
  });

  test('edit offline: error, the form stays', () async {
    cubit.startEdit(sampleExpense());
    cubit.updateAmount('500');
    net.online = false;
    await cubit.save();
    expect(cubit.state.status, AddExpenseStatus.failure);
    expect(cubit.state.message, Strings.offline);
    expect(cubit.state.amountText, '500');
    expect(cubit.state.editing, isNotNull);
  });

  test('delete offline: error, the screen stays on the expense', () async {
    cubit.startEdit(sampleExpense());
    net.online = false;
    await cubit.delete();
    expect(cubit.state.status, AddExpenseStatus.failure);
    expect(cubit.state.message, Strings.offline);
    expect(cubit.state.editing, isNotNull);
  });
}
