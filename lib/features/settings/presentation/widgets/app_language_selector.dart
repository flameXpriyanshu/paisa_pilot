import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/strings.dart';
import '../cubit/language_cubit.dart';
import 'settings_choice.dart';

/// English / हिन्दी for the whole interface and for the AI's notes and
/// answers. Talks to the app-level [LanguageCubit], so every screen (this
/// one included) switches the moment a segment is tapped.
class AppLanguageSelector extends StatelessWidget {
  const AppLanguageSelector({super.key});

  static const _options = <SettingsOption<String>>[
    (value: 'en', label: Strings.languageEnglish, icon: null),
    (value: 'hi', label: Strings.languageHindi, icon: null),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LanguageCubit, String>(
      builder: (context, language) => SettingsChoice<String>(
        icon: Icons.language_rounded,
        title: Strings.settingsAppLanguage,
        help: Strings.settingsAppLanguageHelp,
        options: _options,
        selected: language,
        onChanged: context.read<LanguageCubit>().setLanguage,
      ),
    );
  }
}
