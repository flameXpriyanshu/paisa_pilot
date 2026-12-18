import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// The brand gradient behind the sign-in page. On phones it is a band at
/// the top with rounded bottom corners, so the form card can overlap it.
class BrandBackdrop extends StatelessWidget {
  const BrandBackdrop({super.key, this.rounded = false});

  final bool rounded;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: rounded
            ? const BorderRadius.vertical(
                bottom: Radius.circular(Corners.hero * 1.5),
              )
            : null,
      ),
    );
  }
}
