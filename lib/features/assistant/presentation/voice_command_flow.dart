import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../../core/voice/voice_service.dart';
import '../../settings/data/settings_repository.dart';
import '../data/voice_command.dart';
import 'voice_command_actions.dart';
import 'voice_command_cubit.dart';
import 'voice_command_sheet.dart';

/// Home's mic: the voice sheet, then the command it understood.
///
/// The sheet only works out WHAT to do; the action runs here, after it has
/// closed, so navigation happens from Home's context and not from inside a
/// closing sheet.
Future<void> openVoiceCommand(BuildContext context) async {
  final voice = getIt.isRegistered<VoiceService>()
      ? getIt<VoiceService>()
      : null;
  final locale = getIt.isRegistered<SettingsRepository>()
      ? getIt<SettingsRepository>().voiceLocale
      : SettingsRepository.hindi;
  final command = await showModalBottomSheet<VoiceCommand>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => BlocProvider(
      create: (_) => getIt<VoiceCommandCubit>(),
      child: VoiceCommandSheet(voice: voice, speechLocale: locale),
    ),
  );
  if (command == null || !context.mounted) return;
  await runVoiceCommand(context, command, voice: voice);
}
