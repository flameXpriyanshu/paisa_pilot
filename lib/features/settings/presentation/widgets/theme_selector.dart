import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/strings.dart';
import '../cubit/theme_cubit.dart';
import 'settings_choice.dart';

/// Light / Dark, nothing else: users found a third "System" choice
/// confusing (the app starts from the phone's brightness instead). Talks to
/// the app-level [ThemeCubit], so the whole app (this screen included)
/// repaints the moment a segment is tapped.
class ThemeSelector extends StatelessWidget {
  const ThemeSelector({super.key});

  // A getter, not a constant: the labels follow the app language.
  static List<SettingsOption<ThemeMode>> get _options => [
    (
      value: ThemeMode.light,
      label: Strings.settingsThemeLight,
      icon: Icons.light_mode_rounded,
    ),
    (
      value: ThemeMode.dark,
      label: Strings.settingsThemeDark,
      icon: Icons.dark_mode_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, mode) => SettingsChoice<ThemeMode>(
        icon: Icons.palette_outlined,
        title: Strings.settingsTheme,
        help: Strings.settingsThemeHelp,
        options: _options,
        selected: mode,
        onChanged: context.read<ThemeCubit>().setThemeMode,
      ),
    );
  }
}
