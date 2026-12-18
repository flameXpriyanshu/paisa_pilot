import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';
import 'ai_tag.dart';
import 'icon_badge.dart';

/// One large, tappable way to add an expense: icon badge, title, a one-line
/// hint and a chevron. Big tap targets matter because the sheet is used
/// one-handed, often while paying.
class AddOptionTile extends StatelessWidget {
  const AddOptionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.usesAi = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool usesAi;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Gap.m),
          child: Row(
            children: [
              IconBadge(icon: icon, usesAi: usesAi),
              const SizedBox(width: Gap.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(title, style: context.text.titleMedium),
                        ),
                        if (usesAi) ...[
                          const SizedBox(width: Gap.s),
                          const AiTag(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: context.text.bodySmall),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: context.colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
