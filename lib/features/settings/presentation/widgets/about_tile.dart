import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_mark.dart';
import '../../../../core/widgets/gradient_card.dart';

/// App name, version and what it is built with. Stateful so the version is
/// read from the platform once, not on every rebuild of the screen.
class AboutTile extends StatefulWidget {
  const AboutTile({super.key});

  @override
  State<AboutTile> createState() => _AboutTileState();
}

class _AboutTileState extends State<AboutTile> {
  late final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Gap.m),
      child: Row(
        children: [
          const _LogoTile(),
          const SizedBox(width: Gap.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Strings.appName, style: context.text.titleMedium),
                FutureBuilder<PackageInfo>(
                  future: _info,
                  builder: (context, snapshot) {
                    final info = snapshot.data;
                    // Nothing (not an error) while loading or if the
                    // platform can't say: the version is a nice-to-have.
                    if (info == null) return const SizedBox.shrink();
                    return Text(
                      Strings.settingsVersion(info.version, info.buildNumber),
                      style: context.text.bodySmall,
                    );
                  },
                ),
                const SizedBox(height: Gap.xs),
                Text(Strings.settingsBuiltWith, style: context.text.bodySmall),
                // Flutter collects every package's licence notice; this
                // shows them, as the open-source licences ask.
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => showLicensePage(
                      context: context,
                      applicationName: Strings.appName,
                    ),
                    child: Text(Strings.settingsLicenses),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The app's mark on the brand gradient: a small version of the app icon.
class _LogoTile extends StatelessWidget {
  const _LogoTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(Corners.input),
      ),
      child: Image.asset(
        AppMark.asset,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const Icon(
          Icons.currency_rupee_rounded,
          color: GradientCard.foreground,
        ),
      ),
    );
  }
}
