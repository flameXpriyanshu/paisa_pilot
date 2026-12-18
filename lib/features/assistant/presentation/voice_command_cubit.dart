import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/command_repository.dart';
import '../data/voice_command.dart';
import '../domain/command_rules.dart';
import 'voice_command_state.dart';

/// Turns what the user said or typed into one [VoiceCommand].
///
/// Order: the app's quick rules first (instant for "dark mode", "होम"),
/// then the server's AI, then the app's fallback rules when the server says
/// `unknown` or can't be reached. It never navigates or changes settings:
/// the sheet runs the resolved command, so this stays easy to test.
class VoiceCommandCubit extends Cubit<VoiceCommandState> {
  VoiceCommandCubit(this._repository) : super(const VoiceCommandState());

  final CommandRepository _repository;

  /// Bumped on every submit and reset, so a slow server answer for an
  /// older command is ignored.
  int _generation = 0;

  void listening() =>
      emit(const VoiceCommandState(status: VoiceCommandStatus.listening));

  /// Live words while the user is still talking.
  void heard(String text) {
    if (state.status != VoiceCommandStatus.listening) return;
    emit(
      VoiceCommandState(status: VoiceCommandStatus.listening, transcript: text),
    );
  }

  /// Back to waiting, e.g. listening ended without any words.
  void reset() {
    _generation++;
    emit(VoiceCommandState(transcript: state.transcript));
  }

  Future<void> submit(String text) async {
    final command = text.trim();
    if (state.isBusy) return;
    if (command.isEmpty) {
      reset();
      return;
    }
    final generation = ++_generation;
    emit(
      VoiceCommandState(
        status: VoiceCommandStatus.understanding,
        transcript: command,
      ),
    );

    final quick = CommandRules.quick(command);
    if (quick != null) {
      _finish(quick);
      return;
    }

    VoiceCommand? fromServer;
    try {
      fromServer = await _repository.classify(command);
    } catch (_) {
      // Offline or a server error: the local rules still cover the
      // common commands, so the user isn't left with nothing.
    }
    if (isClosed || generation != _generation) return;
    final resolved =
        fromServer == null || fromServer.action == VoiceAction.unknown
        ? CommandRules.fallback(command)
        : fromServer;
    _finish(resolved);
  }

  void _finish(VoiceCommand command) {
    emit(
      VoiceCommandState(
        status: command.action == VoiceAction.unknown
            ? VoiceCommandStatus.failed
            : VoiceCommandStatus.done,
        transcript: state.transcript,
        command: command,
      ),
    );
  }
}
