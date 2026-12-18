import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/responsive/responsive.dart';
import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/voice/voice_service.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../data/settings_repository.dart';
import '../widgets/about_tile.dart';
import '../widgets/app_language_selector.dart';
import '../widgets/budget_tile.dart';
import '../widgets/privacy_notes.dart';
import '../widgets/profile_header.dart';
import '../widgets/read_aloud_tile.dart';
import '../widgets/settings_section.dart';
import '../widgets/sign_out_button.dart';
import '../widgets/test_voice_button.dart';
import '../widgets/theme_selector.dart';
import '../widgets/voice_gender_selector.dart';
import '../widgets/voice_language_selector.dart';

/// Profile and settings, opened from the avatar on Home. A full-screen page
/// above the tabs (no bottom bar), like Confirm.
///
/// Needs [AuthCubit], ThemeCubit and LanguageCubit above it (all are
/// app-level).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.settings, this.voice});

  final SettingsRepository settings;

  /// Null when the phone has no speech engine: the voice section then hides
  /// the "Test voice" button instead of offering one that can't work.
  final VoiceService? voice;

  /// Settings rows read best in a narrow column, even on a tablet.
  static const maxWidth = 640.0;

  @override
  Widget build(BuildContext context) {
    final side = context.pagePadding;
    return Scaffold(
      appBar: AppBar(title: Text(Strings.settingsTitle)),
      body: SafeArea(
        top: false,
        // Budget and voice values live in SharedPreferences, not in a
        // cubit; rebuilding on every change keeps the rows in step with the
        // budget dialog and the switches.
        child: StreamBuilder<void>(
          stream: settings.changes,
          builder: (context, _) => ListView(
            padding: EdgeInsets.fromLTRB(side, Gap.s, side, Gap.xl),
            children: [
              ResponsiveCenter(
                maxWidth: maxWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _sections(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _sections(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    final speaker = voice;
    const gap = SizedBox(height: Gap.l);
    return [
      // Briefly not signed in while signing out, before the redirect.
      if (auth is AuthAuthenticated) ...[ProfileHeader(user: auth.user), gap],
      SettingsSection(
        title: Strings.settingsLanguage,
        children: const [AppLanguageSelector()],
      ),
      gap,
      SettingsSection(
        title: Strings.settingsAppearance,
        children: const [ThemeSelector()],
      ),
      gap,
      SettingsSection(
        title: Strings.settingsMoney,
        children: [BudgetTile(settings: settings)],
      ),
      gap,
      SettingsSection(
        title: Strings.settingsVoice,
        children: [
          VoiceLanguageSelector(settings: settings),
          VoiceGenderSelector(settings: settings),
          ReadAloudTile(settings: settings),
          if (speaker != null)
            TestVoiceButton(voice: speaker, locale: settings.voiceLocale),
        ],
      ),
      gap,
      SettingsSection(
        title: Strings.settingsPrivacy,
        children: const [PrivacyNotes()],
      ),
      gap,
      SettingsSection(
        title: Strings.settingsAbout,
        children: const [AboutTile()],
      ),
      const SizedBox(height: Gap.xl),
      const SignOutButton(),
    ];
  }
}
