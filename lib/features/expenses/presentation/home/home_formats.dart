import 'package:intl/intl.dart';

import '../../../../core/utils/dates.dart';

/// Small formatting helpers shared by the Home charts and tiles.

/// "12 Dec": short enough for a tooltip or a small insight tile.
/// Built per call so it follows the app language.
String shortDate(DateTime value) =>
    DateFormat('d MMM', displayDateLocale).format(value);

/// Whole-number percentage of [part] in [whole], 0 when [whole] is 0.
/// A ratio for display only, so double division is fine here.
int percentOf(double part, double whole) =>
    whole <= 0 ? 0 : (part / whole * 100).round();
