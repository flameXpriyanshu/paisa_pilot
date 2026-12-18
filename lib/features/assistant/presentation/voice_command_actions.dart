import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/router/routes.dart';
import '../../../core/strings.dart';
import '../../../core/utils/money.dart';
import '../../../core/voice/voice_service.dart';
import '../../expenses/presentation/add/add_expense_flow.dart';
import '../../settings/data/settings_repository.dart';
import '../../settings/presentation/cubit/language_cubit.dart';
import '../../settings/presentation/cubit/theme_cubit.dart';
import '../../settings/presentation/widgets/budget_dialog.dart';
import '../data/voice_command.dart';

/// The short line the assistant shows and says once it knows what to do,
/// in the app language (for a language switch: in the new language).
String commandConfirmation(VoiceCommand command) {
  return switch (command.action) {
    VoiceAction.addExpense => Strings.commandAdding,
    VoiceAction.openAdd => Strings.commandOpeningAdd,
    VoiceAction.showTransactions => switch (command.search ??
        command.category?.displayName) {
      final what? => Strings.commandShowingFiltered(what),
      null => Strings.commandOpeningTransactions,
    },
    VoiceAction.ask => Strings.commandAsking,
    VoiceAction.openHome => Strings.commandOpeningHome,
    VoiceAction.openSettings => Strings.commandOpeningSettings,
    VoiceAction.setTheme =>
      command.theme == ThemeMode.dark
          ? Strings.commandDarkOn
          : Strings.commandLightOn,
    VoiceAction.setLanguage => Strings.commandLanguageSetTo(
      command.language ?? Strings.language,
    ),
    VoiceAction.setBudget => switch (command.budget) {
      final budget? => Strings.commandBudgetSet(formatRupees(budget)),
      null => Strings.commandOpeningBudget,
    },
    VoiceAction.unknown => Strings.commandSorrySpoken,
  };
}

/// Does what [command] asks, after the voice sheet has closed, then says
/// the confirmation aloud.
///
/// Needs ThemeCubit and LanguageCubit above [context] (both are
/// app-level). [settings] and [voice] default to the registered ones.
Future<void> runVoiceCommand(
  BuildContext context,
  VoiceCommand command, {
  SettingsRepository? settings,
  VoiceService? voice,
}) async {
  final prefs =
      settings ??
      (getIt.isRegistered<SettingsRepository>()
          ? getIt<SettingsRepository>()
          : null);
  switch (command.action) {
    case VoiceAction.addExpense:
      // Not awaited: the flow lasts until Confirm closes.
      unawaited(openAddExpenseFlow(context, sentence: command.text));
    case VoiceAction.openAdd:
      unawaited(openAddExpenseFlow(context));
    case VoiceAction.showTransactions:
      context.go(
        Routes.transactionsWith(
          category: command.category,
          search: command.search,
        ),
      );
    case VoiceAction.ask:
      context.go(Routes.askWith(command.text));
    case VoiceAction.openHome:
      context.go(Routes.home);
    case VoiceAction.openSettings:
      unawaited(context.push(Routes.settings));
    case VoiceAction.setTheme:
      final theme = command.theme;
      if (theme != null) {
        unawaited(context.read<ThemeCubit>().setThemeMode(theme));
      }
    case VoiceAction.setLanguage:
      final language = command.language;
      if (language != null) {
        unawaited(context.read<LanguageCubit>().setLanguage(language));
      }
    case VoiceAction.setBudget:
      final budget = command.budget;
      if (prefs == null) break;
      if (budget != null) {
        unawaited(prefs.setMonthlyBudget(budget));
      } else {
        unawaited(showBudgetDialog(context, prefs));
      }
    case VoiceAction.unknown:
      return;
  }
  // The answer is read aloud by Ask itself when the user turned that on.
  if (command.action == VoiceAction.ask) return;
  speakInAppLanguage(commandConfirmation(command), voice: voice);
}

/// Says [text] in the app language's voice. Never waits and never throws:
/// talking must not hold up what the user asked for.
void speakInAppLanguage(String text, {VoiceService? voice}) {
  final speaker =
      voice ??
      (getIt.isRegistered<VoiceService>() ? getIt<VoiceService>() : null);
  if (speaker == null) return;
  final locale = Strings.language == 'hi'
      ? SettingsRepository.hindi
      : SettingsRepository.english;
  unawaited(speaker.speak(text, locale: locale).catchError((Object _) {}));
}
