import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// The small tinted square in front of every Settings row. One shape and
/// size for all rows, so the text of every row starts at the same x.
class SettingsIcon extends StatelessWidget {
  const SettingsIcon(this.icon, {super.key, this.color});

  /// Width and height; rows use it to indent their dividers.
  static const size = 36.0;

  final IconData icon;

  /// Defaults to the primary colour; Sign out and similar use others.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? context.colors.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Corners.input - 2),
      ),
      child: Icon(icon, size: 20, color: tint),
    );
  }
}
