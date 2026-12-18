import 'package:dio/dio.dart';

/// A Dio whose "network" the test controls. Requests go through the real
/// repositories and the real [ApiFailure] mapping:
/// - [online] false → every request fails like a phone with no internet
///   (`DioExceptionType.connectionError`);
/// - [statusFor] → a fake server error (401, 422, 429, 500…) for a path;
/// - otherwise [responses] answers by path ("/expenses", "/summary"…).
class FakeNetwork {
  FakeNetwork() {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          calls.add(options.path);
          if (!online) {
            return handler.reject(
              DioException.connectionError(
                requestOptions: options,
                reason: 'No internet (test)',
              ),
            );
          }
          // "POST /expenses" beats "/expenses", so one method can fail alone.
          final key = '${options.method} ${options.path}';
          final status = statusFor[key] ?? statusFor[options.path];
          if (status != null) {
            return handler.reject(
              DioException.badResponse(
                statusCode: status,
                requestOptions: options,
                response: Response<dynamic>(
                  requestOptions: options,
                  statusCode: status,
                  data: errorBodies[key] ?? errorBodies[options.path],
                ),
              ),
            );
          }
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: responses[key] ?? responses[options.path],
            ),
          );
        },
      ),
    );
  }

  final dio = Dio(BaseOptions(baseUrl: 'https://test.invalid'));
  bool online = true;
  final responses = <String, Object?>{};
  final statusFor = <String, int>{};
  final errorBodies = <String, Object?>{};
  final calls = <String>[];
}

/// One expense as the server sends it.
Map<String, dynamic> expenseJson({
  String id = 'e1',
  num amount = 450,
  String merchant = 'Swiggy',
}) => {
  'id': id,
  'amount': amount,
  'merchant': merchant,
  'category': 'Food',
  'payment_mode': 'UPI',
  'spent_at': '2026-12-17',
  'source': 'text',
};

Map<String, dynamic> pageJson(
  List<Map<String, dynamic>> items, {
  bool hasMore = false,
}) => {'items': items, 'has_more': hasMore};

const summaryJson = <String, dynamic>{
  'month': '2026-12',
  'total': 450,
  'last_month_total': 0,
  'expense_count': 1,
  'top_categories': <Object>[],
};
