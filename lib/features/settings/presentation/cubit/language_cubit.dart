import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/strings.dart';
import '../../data/settings_repository.dart';

/// The app language: "en" or "hi". It sits above MaterialApp, like
/// ThemeCubit, so a change reaches every screen at once.
///
/// It is the only writer of [Strings.language] and [Strings.voiceGender]:
/// the values are set BEFORE each emit, so anything that rebuilds on the
/// new state already reads the new words. The saved value in
/// [SettingsRepository] is the source of truth (the same `changes` pattern
/// as ThemeCubit).
class LanguageCubit extends Cubit<String> {
  LanguageCubit(this._settings)
    : super(_apply(_settings.appLanguage, _settings.voiceGender)) {
    _subscription = _settings.changes.listen(
      (_) => _emit(_settings.appLanguage),
    );
  }

  final SettingsRepository _settings;
  late final StreamSubscription<void> _subscription;

  static String _apply(String language, String gender) {
    // Hindi first-person verbs follow the assistant's voice ("सुन रही हूँ").
    Strings.voiceGender = gender;
    return Strings.language = language;
  }

  void _emit(String language) {
    if (isClosed) return;
    // The gender can change without the language (Settings > Voice); the
    // next build picks it up, Settings itself rebuilds on `changes`.
    Strings.voiceGender = _settings.voiceGender;
    if (language == state) return;
    emit(_apply(language, _settings.voiceGender));
  }

  /// Applies [language] right away (no wait for the disk), then saves it.
  /// The server reads the saved value on every request (X-App-Language),
  /// so AI notes and answers switch too.
  Future<void> setLanguage(String language) async {
    _emit(language);
    await _settings.setAppLanguage(language);
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
