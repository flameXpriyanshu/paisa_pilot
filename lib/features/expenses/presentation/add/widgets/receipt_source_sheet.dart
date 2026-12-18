import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import 'icon_badge.dart';

/// Small sheet: take a photo or pick one from the gallery.
/// [show] returns the chosen source, or null if the user dismissed it.
class ReceiptSourceSheet extends StatelessWidget {
  const ReceiptSourceSheet({super.key});

  static Future<ImageSource?> show(BuildContext context) =>
      showModalBottomSheet<ImageSource>(
        context: context,
        useRootNavigator: true,
        builder: (_) => const ReceiptSourceSheet(),
      );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.s, 0, Gap.s, Gap.m),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SourceTile(
              icon: Icons.photo_camera_outlined,
              label: Strings.takePhoto,
              source: ImageSource.camera,
            ),
            _SourceTile(
              icon: Icons.photo_library_outlined,
              label: Strings.chooseFromGallery,
              source: ImageSource.gallery,
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.icon,
    required this.label,
    required this.source,
  });

  final IconData icon;
  final String label;
  final ImageSource source;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: IconBadge(icon: icon),
      title: Text(label, style: context.text.titleSmall),
      onTap: () => Navigator.pop(context, source),
    );
  }
}
