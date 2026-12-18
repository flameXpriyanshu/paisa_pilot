import 'package:flutter/material.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import 'ai_avatar.dart';

/// First visit to Ask: what the assistant can do, plus ready-made questions
/// so the user doesn't face a blank box.
class AskEmptyState extends StatelessWidget {
  const AskEmptyState({super.key, required this.onSuggestion});

  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Gap.l),
        child: Column(
          children: [
            const AiAvatar(size: 72),
            const SizedBox(height: Gap.l),
            Text(
              Strings.askEmptyTitle,
              textAlign: TextAlign.center,
              style: context.text.headlineSmall,
            ),
            const SizedBox(height: Gap.s),
            Text(
              Strings.askEmptySubtitle,
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Gap.l),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: Gap.s,
              runSpacing: Gap.s,
              children: [
                for (final question in Strings.askChips)
                  ActionChip(
                    avatar: Icon(
                      Icons.auto_awesome_outlined,
                      size: 16,
                      color: context.colors.primary,
                    ),
                    label: Text(question),
                    onPressed: () => onSuggestion(question),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
