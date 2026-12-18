import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/features/expenses/data/expense.dart';

/// `POST /extract` notes (docs/API.md). Kept apart from expense_test.dart
/// so this file and the summary tests can change independently.
void main() {
  group('ExtractionResult.fromJson note', () {
    test('reads what was bought, with no merchant', () {
      final result = ExtractionResult.fromJson({
        'extracted': true,
        'amount': 200,
        'merchant': null,
        'spent_at': '2026-12-17',
        'category': 'Groceries',
        'payment_mode': null,
        'note': 'Dal and oil',
        'confidence': {'amount': 0.95, 'category': 0.9},
      });
      expect(result.note, 'Dal and oil');
      expect(result.merchant, isNull);
      expect(result.category, ExpenseCategory.groceries);
    });

    test('keeps a Hindi note as written', () {
      final result = ExtractionResult.fromJson({
        'extracted': true,
        'note': 'दाल और तेल',
      });
      expect(result.note, 'दाल और तेल');
    });

    test('null or missing note reads as null (older servers)', () {
      expect(
        ExtractionResult.fromJson({'extracted': true, 'note': null}).note,
        isNull,
      );
      expect(ExtractionResult.fromJson({'extracted': true}).note, isNull);
      expect(ExtractionResult.empty.note, isNull);
    });
  });
}
