import 'package:flutter/material.dart';

import '../../../../../core/utils/money.dart';
import '../../../../../core/widgets/amount_text.dart';

/// An amount that counts up from 0 (or from the previous value after a
/// refresh) to [amount]. A moving number draws the eye to the month's total
/// and makes a refresh visibly "land".
class CountUpAmount extends StatelessWidget {
  const CountUpAmount(this.amount, {super.key, this.style, this.color});

  /// Rupees, e.g. 12400.
  final double amount;
  final TextStyle? style;
  final Color? color;

  static const _duration = Duration(milliseconds: 800);

  @override
  Widget build(BuildContext context) {
    // Screen readers hear the final amount once, not every frame.
    return Semantics(
      label: formatRupees(amount),
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: amount),
          duration: _duration,
          curve: Curves.easeOutExpo,
          builder: (context, value, _) => AmountText(
            // Whole rupees while counting, so paise don't flicker; the
            // exact amount once the animation has finished.
            value == amount ? amount : value.roundToDouble(),
            style: style,
            color: color,
          ),
        ),
      ),
    );
  }
}
