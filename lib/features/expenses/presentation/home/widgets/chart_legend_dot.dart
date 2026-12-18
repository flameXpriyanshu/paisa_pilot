import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';

/// "● Highest day": a coloured dot and a short label, used as a tiny chart
/// legend so the highlighted bars explain themselves.
class ChartLegendDot extends StatelessWidget {
  const ChartLegendDot({super.key, required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: Gap.xs + 2),
        Text(label, style: context.text.labelSmall),
      ],
    );
  }
}
