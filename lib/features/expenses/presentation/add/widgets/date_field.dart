import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/dates.dart';
import 'form_section.dart';

/// Looks like a text field but opens the date picker on tap, so the user
/// can't type an invalid date.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.date,
    required this.onTap,
    required this.low,
    this.error,
  });

  final DateTime date;
  final VoidCallback onTap;
  final bool low;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(Corners.input),
      onTap: onTap,
      child: InputDecorator(
        decoration: confirmFieldDecoration(
          low: low,
          error: error,
          prefixIcon: const Icon(Icons.calendar_today_outlined),
          suffixIcon: const Icon(Icons.expand_more_rounded),
        ),
        child: Text(formatLongDate(date), style: context.text.bodyLarge),
      ),
    );
  }
}
