import '../../../../core/models/expense_category.dart';
import '../../../../core/router/route_requests.dart';
import '../../../../core/router/routes.dart';

/// "Show the Food transactions" from the voice assistant: a filter and a
/// search to apply once (see [RouteRequests]).
class TransactionsRequest {
  const TransactionsRequest({required this.id, this.category, this.query = ''});

  final String id;
  final ExpenseCategory? category;
  final String query;

  /// Null for a plain `/transactions` (a tap on the tab).
  static TransactionsRequest? fromUri(Uri uri) {
    final params = uri.queryParameters;
    final id = params[RouteRequests.param];
    if (id == null || id.isEmpty) return null;
    return TransactionsRequest(
      id: id,
      category: ExpenseCategory.fromApi(params[Routes.categoryParam]),
      query: params[Routes.searchParam]?.trim() ?? '',
    );
  }
}
