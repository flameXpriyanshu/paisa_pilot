import 'package:flutter/material.dart';

import '../../../../../core/models/payment_mode.dart';
import '../../../../../core/responsive/responsive.dart';

/// UPI / Card / Cash / Other as one segmented control: exactly one choice,
/// all options visible, one tap to change.
///
/// Starts with nothing selected when the AI couldn't tell, so the user
/// must pick (the validator then reports "Pick how you paid").
class PaymentModeSelector extends StatelessWidget {
  const PaymentModeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final PaymentMode? selected;
  final ValueChanged<PaymentMode> onChanged;

  static IconData _icon(PaymentMode mode) => switch (mode) {
    PaymentMode.upi => Icons.qr_code_2_rounded,
    PaymentMode.card => Icons.credit_card_rounded,
    PaymentMode.cash => Icons.payments_outlined,
    PaymentMode.other => Icons.more_horiz_rounded,
  };

  @override
  Widget build(BuildContext context) {
    // Icons only where there is room; on a phone four labels plus icons
    // would get squeezed.
    final showIcons = !context.isCompact;
    final selected = this.selected;
    return SegmentedButton<PaymentMode>(
      segments: [
        for (final mode in PaymentMode.values)
          ButtonSegment(
            value: mode,
            label: Text(mode.displayName),
            icon: showIcons ? Icon(_icon(mode)) : null,
          ),
      ],
      selected: {?selected},
      emptySelectionAllowed: true,
      showSelectedIcon: false,
      onSelectionChanged: (modes) {
        // Tapping the selected segment would clear it; keep it instead.
        if (modes.isNotEmpty) onChanged(modes.first);
      },
    );
  }
}
