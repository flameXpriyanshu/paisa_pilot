import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import 'settings_icon.dart';

/// A titled group of Settings rows: a section header above one card, with
/// thin dividers between the rows (like the phone's own Settings app).
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  /// Dividers start under the row text, not under the icon, so the icons
  /// read as one column.
  static const _dividerIndent = Gap.m + SettingsIcon.size + Gap.sm;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: title),
        AppCard(
          // Rows bring their own padding, so their ripples reach the edges.
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const Divider(indent: _dividerIndent),
                child,
              ],
            ],
          ),
        ),
      ],
    );
  }
}
