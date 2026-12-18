import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/models/expense_category.dart';
import '../../../core/network/api_failure.dart';
import '../../../core/utils/dates.dart';
import 'expense.dart';

enum ExpenseChangeType { created, updated, deleted }

/// Broadcast after any successful write, so open screens can refresh.
class ExpenseChange {
  const ExpenseChange(this.type, this.id);

  final ExpenseChangeType type;
  final String id;
}

/// The only class that calls the expense endpoints. Cubits use it and never
/// touch Dio; every network error comes out as an [ApiFailure].
class ExpenseRepository {
  ExpenseRepository(this._dio);

  final Dio _dio;
  final _changes = StreamController<ExpenseChange>.broadcast();

  /// Home and Transactions listen to this to reload after a save or delete.
  Stream<ExpenseChange> get changes => _changes.stream;

  Future<ExpensePage> list({
    int limit = 30,
    int offset = 0,
    String? query,
    ExpenseCategory? category,
  }) => _guard(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/expenses',
      queryParameters: {
        'limit': limit,
        'offset': offset,
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        if (category != null) 'category': category.label,
      },
    );
    return ExpensePage.fromJson(response.data!);
  });

  Future<MonthSummary> summary(DateTime month) => _guard(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/summary',
      queryParameters: {'month': toApiMonth(month)},
    );
    return MonthSummary.fromJson(response.data!);
  });

  /// Throws an [ApiFailure] of kind `duplicate` when the server thinks this
  /// was just added; call again with [allowDuplicate] to add it anyway.
  Future<Expense> create(ExpenseDraft draft, {bool allowDuplicate = false}) =>
      _guard(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          '/expenses',
          data: draft.toCreateJson(),
          queryParameters: {'allow_duplicate': allowDuplicate},
        );
        final expense = Expense.fromJson(response.data!);
        _changes.add(ExpenseChange(ExpenseChangeType.created, expense.id));
        return expense;
      });

  Future<Expense> update(String id, ExpenseDraft draft) => _guard(() async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/expenses/$id',
      data: draft.toUpdateJson(),
    );
    final expense = Expense.fromJson(response.data!);
    _changes.add(ExpenseChange(ExpenseChangeType.updated, expense.id));
    return expense;
  });

  Future<void> delete(String id) => _guard(() async {
    await _dio.delete<void>('/expenses/$id');
    _changes.add(ExpenseChange(ExpenseChangeType.deleted, id));
  });

  /// Sends a typed sentence or receipt text to the AI. The server gives up
  /// after 10 seconds; the 12-second limit here is a safety net.
  Future<ExtractionResult> extract(String text, ExpenseSource source) =>
      _guard(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          '/extract',
          data: {'text': text, 'source': source.name},
          options: Options(receiveTimeout: const Duration(seconds: 12)),
        );
        return ExtractionResult.fromJson(response.data!);
      });

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw ApiFailure.fromDio(e);
    }
  }
}
