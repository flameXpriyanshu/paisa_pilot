import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import 'settings_icon.dart';

/// One Settings row: icon, title, optional subtitle and a trailing widget
/// (chevron, switch, …). Built by hand instead of with ListTile so rows with
/// a switch, a chevron or nothing all keep the same height and padding.
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final sub = subtitle;
    final end = trailing;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        // 56 is Material's minimum height for a two-line row (and keeps the
        // tap target well above 48).
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.m,
            vertical: Gap.sm,
          ),
          child: Row(
            children: [
              SettingsIcon(icon),
              const SizedBox(width: Gap.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: context.text.titleSmall),
                    if (sub != null) ...[
                      const SizedBox(height: 2),
                      Text(sub, style: context.text.bodySmall),
                    ],
                  ],
                ),
              ),
              if (end != null) ...[const SizedBox(width: Gap.s), end],
            ],
          ),
        ),
      ),
    );
  }
}
