import 'package:equatable/equatable.dart';

import '../data/voice_command.dart';

/// idle (waiting for a tap or typing) → listening → understanding →
/// done (a [VoiceCommand] to run) or failed (didn't understand).
enum VoiceCommandStatus { idle, listening, understanding, done, failed }

class VoiceCommandState extends Equatable {
  const VoiceCommandState({
    this.status = VoiceCommandStatus.idle,
    this.transcript = '',
    this.command,
  });

  final VoiceCommandStatus status;

  /// What the user has said (live while listening) or typed.
  final String transcript;

  /// Set when [status] is done.
  final VoiceCommand? command;

  bool get isBusy =>
      status == VoiceCommandStatus.understanding ||
      status == VoiceCommandStatus.done;

  @override
  List<Object?> get props => [status, transcript, command];
}
