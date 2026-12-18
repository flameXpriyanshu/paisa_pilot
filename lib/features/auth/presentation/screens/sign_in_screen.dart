import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_theme.dart';
import '../widgets/brand_backdrop.dart';
import '../widgets/brand_header.dart';
import '../widgets/sign_in_card.dart';

/// App name, pitch, and the sign-in card (email form + Google).
///
/// Navigation after success is not handled here: go_router redirects to
/// Home as soon as AuthCubit emits AuthAuthenticated.
///
/// Phones: a gradient band at the top with the card overlapping it.
/// Bigger screens: a full gradient page with the card centred.
class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  /// Wide enough for a comfortable form, narrow enough to look like a card.
  static const _maxCardWidth = 440.0;

  /// Height of the gradient band on phones; the card starts inside it.
  static const _bandHeight = 320.0;

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Light status-bar icons on the dark gradient.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: constraints.maxWidth,
                minHeight: constraints.maxHeight,
              ),
              child: Stack(
                alignment: compact ? Alignment.topCenter : Alignment.center,
                children: [
                  if (compact)
                    const Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: _bandHeight,
                      child: BrandBackdrop(rounded: true),
                    )
                  else
                    const Positioned.fill(child: BrandBackdrop()),
                  SafeArea(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _maxCardWidth,
                      ),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          context.pagePadding,
                          compact ? Gap.xl : Gap.xxl,
                          context.pagePadding,
                          Gap.xl,
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            BrandHeader(),
                            SizedBox(height: Gap.xl),
                            SignInCard(),
                          ],
                        ),
                      ),
                    ),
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
