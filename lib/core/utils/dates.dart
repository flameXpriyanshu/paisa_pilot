import 'package:intl/intl.dart';

import '../strings.dart';

/// Date helpers. Expenses have a calendar date (no time), sent to the API as
/// `YYYY-MM-DD`.

final _apiFormat = DateFormat('yyyy-MM-dd');
final _monthApiFormat = DateFormat('yyyy-MM');

/// The locale for dates on screen: Hindi month and day names when the app
/// is in Hindi. Hindi needs `initializeDateFormatting()` (main.dart calls
/// it); until then, or in English, null means intl's default English.
String? get displayDateLocale =>
    Strings.language == 'hi' && DateFormat.localeExists('hi') ? 'hi' : null;

/// Strips the time: 15 Dec 2026 18:30 → 15 Dec 2026 00:00.
DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String toApiDate(DateTime value) => _apiFormat.format(value);

/// Parses `YYYY-MM-DD` as a local calendar date.
DateTime fromApiDate(String value) => dateOnly(DateTime.parse(value));

String toApiMonth(DateTime value) => _monthApiFormat.format(value);

/// "December" (or "दिसंबर").
String monthName(DateTime value) =>
    DateFormat.MMMM(displayDateLocale).format(value);

/// "15 Dec 2026", used in form fields.
String formatLongDate(DateTime value) =>
    DateFormat('d MMM yyyy', displayDateLocale).format(value);

/// "Mon, 15 Dec", used for day headers.
String formatDayHeader(DateTime value) =>
    DateFormat('EEE, d MMM', displayDateLocale).format(value);
