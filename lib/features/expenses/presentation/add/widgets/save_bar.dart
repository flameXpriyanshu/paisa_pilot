import 'package:flutter/material.dart';

import '../../../../../core/responsive/responsive.dart';
import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';

/// Full-width Save button pinned to the bottom of Confirm, above the
/// system gesture bar. Pinned so the user never has to scroll to save.
///
/// [error] shows save failures that don't belong to one field (offline,
/// server error) right above the button, where the user is looking.
class SaveBar extends StatelessWidget {
  const SaveBar({
    super.key,
    required this.saving,
    required this.onSave,
    required this.maxWidth,
    this.error,
    this.enabled = true,
  });

  final bool saving;
  final VoidCallback onSave;
  final double maxWidth;
  final String? error;

  /// False while something else is busy (e.g. deleting): the button is
  /// greyed out but shows no spinner, because it isn't the one working.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            context.pagePadding,
            Gap.sm,
            context.pagePadding,
            Gap.sm,
          ),
          // Not ResponsiveCenter: its Align would stretch this bar to the
          // full screen height. Center with heightFactor 1 hugs the content.
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error != null) ...[
                    Text(
                      error,
                      textAlign: TextAlign.center,
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.error,
                      ),
                    ),
                    const SizedBox(height: Gap.s),
                  ],
                  FilledButton.icon(
                    onPressed: saving || !enabled ? null : onSave,
                    icon: saving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_rounded),
                    label: Text(Strings.save),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
