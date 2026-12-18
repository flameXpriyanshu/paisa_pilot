import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../add_expense_state.dart';
import 'ai_tag.dart';

/// What the AI read: the receipt thumbnail (tap to zoom) or the sentence
/// the user typed, so they can compare it with the filled-in fields.
/// Shows nothing for manual entry.
class SourcePreview extends StatelessWidget {
  const SourcePreview({super.key, required this.state});

  final AddExpenseState state;

  @override
  Widget build(BuildContext context) {
    final receiptPath = state.receiptPath;
    final typed = state.typedText;
    if (receiptPath == null && typed == null) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.sm),
        child: Row(
          children: [
            if (receiptPath != null)
              _ReceiptThumbnail(path: receiptPath)
            else
              const _QuoteBadge(),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: Gap.s,
                    runSpacing: Gap.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        receiptPath != null
                            ? Strings.receipt
                            : Strings.youTyped,
                        style: context.text.labelMedium,
                      ),
                      AiTag(label: Strings.filledByAi),
                    ],
                  ),
                  const SizedBox(height: Gap.xs),
                  Text(
                    receiptPath != null ? Strings.tapToZoom : '“$typed”',
                    style: receiptPath != null
                        ? context.text.bodySmall
                        : context.text.bodyLarge,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiptThumbnail extends StatelessWidget {
  const _ReceiptThumbnail({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(Corners.input);
    return InkWell(
      borderRadius: radius,
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: InteractiveViewer(child: Image.file(File(path))),
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.file(
          File(path),
          width: 56,
          height: 72,
          fit: BoxFit.cover,
          semanticLabel: Strings.receipt,
        ),
      ),
    );
  }
}

class _QuoteBadge extends StatelessWidget {
  const _QuoteBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: context.colors.secondaryContainer,
        borderRadius: BorderRadius.circular(Corners.input),
      ),
      child: Icon(
        Icons.format_quote_rounded,
        color: context.colors.onSecondaryContainer,
      ),
    );
  }
}
