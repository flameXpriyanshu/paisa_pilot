import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/core/models/payment_mode.dart';
import 'package:paisa_pilot/core/network/api_failure.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/core/utils/dates.dart';

void main() {
  setUpAll(initializeDateFormatting);
  tearDown(() => Strings.language = 'en');

  test('English by default', () {
    expect(Strings.addExpense, 'Add expense');
    expect(Strings.greeting('Priya'), 'Hi, Priya');
    expect(Strings.expenseCount(3), '3 expenses');
  });

  test('Hindi when the language is "hi"', () {
    Strings.language = 'hi';
    expect(Strings.addExpense, 'खर्च जोड़ें');
    expect(Strings.today, 'आज');
    expect(Strings.greeting('Priya'), 'नमस्ते, Priya');
    expect(Strings.expenseCount(3), '3 खर्च');
    expect(Strings.askChips, hasLength(3));
    // Brand and amounts stay as they are.
    expect(Strings.appName, 'PaisaPilot');
    expect(Strings.amountInvalid, contains('₹10,00,000'));
  });

  test('category and payment names follow the language, API values do not', () {
    Strings.language = 'hi';
    expect(ExpenseCategory.food.displayName, 'खाना');
    expect(ExpenseCategory.food.label, 'Food');
    expect(PaymentMode.cash.displayName, 'नकद');
    expect(PaymentMode.upi.displayName, 'UPI');
    expect(PaymentMode.cash.label, 'Cash');

    Strings.language = 'en';
    expect(ExpenseCategory.food.displayName, 'Food');
    expect(PaymentMode.cash.displayName, 'Cash');
  });

  test('dates on screen use Hindi month names, API dates never change', () {
    final day = DateTime(2026, 12, 15);
    expect(monthName(day), 'December');

    Strings.language = 'hi';
    expect(monthName(day), 'दिसंबर');
    // Western digits stay.
    expect(formatLongDate(day), contains('2026'));
    expect(toApiDate(day), '2026-12-15');
  });

  test('a known server validation error uses the app\'s Hindi text', () {
    final options = RequestOptions(path: '/expenses');
    final failure = ApiFailure.fromDio(
      DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: options,
          statusCode: 422,
          data: {
            'error': {
              'code': 'validation_error',
              'message': 'Enter an amount between ₹1 and ₹10,00,000',
              'field': 'amount',
            },
          },
        ),
      ),
    );
    expect(failure.message, 'Enter an amount between ₹1 and ₹10,00,000');
    Strings.language = 'hi';
    expect(failure.message, Strings.amountInvalid);
  });

  test('Hindi first-person lines follow the voice gender', () {
    addTearDown(() => Strings.voiceGender = 'female');
    Strings.language = 'hi';
    expect(Strings.commandListening, 'सुन रही हूँ…');
    expect(Strings.commandUnderstanding, 'समझ रही हूँ…');
    expect(Strings.commandOpeningTransactions, contains('खोल रही हूँ'));
    expect(Strings.commandNotUnderstood, contains('समझ नहीं पाई'));

    Strings.voiceGender = 'male';
    expect(Strings.commandListening, 'सुन रहा हूँ…');
    expect(Strings.commandUnderstanding, 'समझ रहा हूँ…');
    expect(Strings.commandOpeningTransactions, contains('खोल रहा हूँ'));
    expect(Strings.commandNotUnderstood, contains('समझ नहीं पाया'));

    // English has no gendered verbs.
    Strings.language = 'en';
    expect(Strings.commandListening, 'Listening…');
  });
}
