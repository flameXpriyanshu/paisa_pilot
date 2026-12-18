import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/settings_repository.dart';

/// The app-wide light/dark choice. It sits above MaterialApp, so a change
/// repaints every screen at once.
///
/// The saved value in [SettingsRepository] is the source of truth: the
/// cubit re-reads it on every `changes` event, so the theme stays right even
/// if something other than this cubit saves it.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._settings) : super(_settings.themeMode) {
    _subscription = _settings.changes.listen((_) => emit(_settings.themeMode));
  }

  final SettingsRepository _settings;
  late final StreamSubscription<void> _subscription;

  /// Applies [mode] right away (no wait for the disk), then saves it.
  /// Only light and dark exist; "system" becomes the phone's current one.
  Future<void> setThemeMode(ThemeMode mode) async {
    final resolved = _settings.resolveThemeMode(mode);
    emit(resolved);
    await _settings.setThemeMode(resolved);
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
