import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/money.dart';

/// Shows an amount in rupees with Indian grouping, e.g. ₹1,20,000.
///
/// Always uses tabular (equal-width) digits, so amounts in a list line up
/// and a changing total does not jiggle as its digits change.
class AmountText extends StatelessWidget {
  const AmountText(
    this.amount, {
    super.key,
    this.style,
    this.color,
    this.textAlign,
  });

  /// Rupees, e.g. 450.5 for ₹450.50.
  final double amount;
  final TextStyle? style;
  final Color? color;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final base = style ?? context.text.bodyLarge ?? const TextStyle();
    return Text(
      formatRupees(amount),
      style: base.copyWith(
        color: color,
        fontFeatures: AppTypography.tabularFigures,
      ),
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.fade,
      softWrap: false,
    );
  }
}
