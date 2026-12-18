import 'package:flutter/material.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';

/// "──── or ────" between the email form and the Google button.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: Divider()),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
        child: Text(Strings.orDivider, style: context.text.labelMedium),
      ),
      const Expanded(child: Divider()),
    ],
  );
}
