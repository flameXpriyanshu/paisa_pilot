import '../models/expense_category.dart';
import 'route_requests.dart';

/// Route paths, in one place so screens never hard-code strings.
abstract final class Routes {
  static const splash = '/splash';
  static const signIn = '/sign-in';
  static const home = '/home';
  static const transactions = '/transactions';
  static const ask = '/ask';

  /// Full-screen, above the tabs. Expects an AddExpenseCubit as `extra`.
  static const confirm = '/confirm';

  /// Full-screen profile and settings, above the tabs (no bottom bar).
  static const settings = '/settings';

  // Query parameters for one-shot requests (see RouteRequests).
  static const categoryParam = 'category';
  static const searchParam = 'q';
  static const questionParam = 'q';

  /// Transactions with this filter and search applied once, e.g.
  /// `/transactions?category=Food&q=Swiggy&req=…`. Null fields clear them.
  static String transactionsWith({ExpenseCategory? category, String? search}) {
    final query = search?.trim() ?? '';
    return Uri(
      path: transactions,
      queryParameters: {
        if (category != null) categoryParam: category.label,
        if (query.isNotEmpty) searchParam: query,
        RouteRequests.param: RouteRequests.newId(),
      },
    ).toString();
  }

  /// Ask, sending [question] once when it opens.
  static String askWith(String question) => Uri(
    path: ask,
    queryParameters: {
      questionParam: question.trim(),
      RouteRequests.param: RouteRequests.newId(),
    },
  ).toString();
}
