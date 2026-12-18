import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/server_warmup.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/voice/voice_service.dart';
import '../../settings/data/settings_repository.dart';
import 'voice_command_actions.dart';
import 'voice_command_cubit.dart';
import 'voice_command_state.dart';
import 'widgets/command_suggestions.dart';
import 'widgets/command_text_field.dart';
import 'widgets/live_transcript.dart';
import 'widgets/voice_orb.dart';

/// The voice assistant: opens listening, shows the words live, works out
/// the command and closes with it (`Navigator.pop(command)`); the caller
/// runs it (see voice_command_flow.dart).
///
/// Needs a [VoiceCommandCubit] above it. Without a [voice] (widget tests,
/// a phone without speech) or with the mic denied, typing still works.
class VoiceCommandSheet extends StatefulWidget {
  const VoiceCommandSheet({
    super.key,
    this.voice,
    this.speechLocale = SettingsRepository.hindi,
    this.autoListen = true,
  });

  final VoiceService? voice;

  /// "hi-IN" or "en-IN" for the recognizer.
  final String speechLocale;

  /// Start listening as soon as the sheet opens.
  final bool autoListen;

  /// How long the success state shows before the sheet closes: long
  /// enough to read "Opening your transactions…", short enough to feel
  /// instant.
  static const successPause = Duration(milliseconds: 650);

  @override
  State<VoiceCommandSheet> createState() => _VoiceCommandSheetState();
}

class _VoiceCommandSheetState extends State<VoiceCommandSheet> {
  final _level = ValueNotifier<double>(0);

  /// Bumped for every listening session, so late words or a late "done"
  /// from an older one are ignored.
  int _session = 0;

  /// No speech engine, or the microphone permission was refused.
  late bool _micOff = widget.voice == null;

  VoiceCommandCubit get _cubit => context.read<VoiceCommandCubit>();

  @override
  void initState() {
    super.initState();
    // The server will be asked in a moment: wake it if it is asleep.
    warmUpServer();
    if (!_micOff && widget.autoListen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _listen());
    }
  }

  @override
  void dispose() {
    _session++;
    final voice = widget.voice;
    if (voice != null && voice.isListening) voice.stopListening();
    _level.dispose();
    super.dispose();
  }

  Future<void> _listen() async {
    final voice = widget.voice;
    if (!mounted || voice == null || _cubit.state.isBusy) return;
    final ready = await voice.initSpeech();
    if (!mounted) return;
    if (!ready) {
      setState(() => _micOff = true);
      return;
    }
    final session = ++_session;
    _cubit.listening();
    await voice.startListening(
      locale: widget.speechLocale,
      onSoundLevel: (level) {
        if (mounted && session == _session) _level.value = level;
      },
      onResult: (text, isFinal) {
        if (!mounted || session != _session) return;
        _cubit.heard(text);
        if (isFinal) _finishListening();
      },
      onDone: () {
        if (mounted && session == _session) _finishListening();
      },
    );
  }

  /// Ends the session and runs what was heard (or waits again if nothing).
  void _finishListening() {
    _session++;
    _level.value = 0;
    if (_cubit.state.status != VoiceCommandStatus.listening) return;
    final heard = _cubit.state.transcript;
    if (heard.trim().isEmpty) {
      _cubit.reset();
    } else {
      _cubit.submit(heard);
    }
  }

  void _onOrbTap() {
    switch (_cubit.state.status) {
      case VoiceCommandStatus.listening:
        // Don't wait for the recognizer's pause: go with the words so far.
        widget.voice?.stopListening();
        _finishListening();
      case VoiceCommandStatus.idle || VoiceCommandStatus.failed:
        _listen();
      case VoiceCommandStatus.understanding || VoiceCommandStatus.done:
        break;
    }
  }

  /// A typed command or a tapped suggestion.
  void _run(String text) {
    if (_cubit.state.status == VoiceCommandStatus.listening) {
      _session++;
      _level.value = 0;
      widget.voice?.stopListening();
    }
    FocusScope.of(context).unfocus();
    _cubit.submit(text);
  }

  void _onStateChanged(BuildContext _, VoiceCommandState state) {
    final command = state.command;
    if (state.status == VoiceCommandStatus.done && command != null) {
      // Show the success line for a moment, then close and act.
      Future<void>.delayed(VoiceCommandSheet.successPause, () {
        if (mounted) Navigator.of(context).pop(command);
      });
    } else if (state.status == VoiceCommandStatus.failed) {
      speakInAppLanguage(Strings.commandSorrySpoken, voice: widget.voice);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final dark = context.theme.brightness == Brightness.dark;
    return BlocConsumer<VoiceCommandCubit, VoiceCommandState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStateChanged,
      builder: (context, state) => Padding(
        padding: EdgeInsets.fromLTRB(Gap.m, 0, Gap.m, Gap.l + bottomInset),
        child: SingleChildScrollView(
          child: ResponsiveCenter(
            maxWidth: 560,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  Strings.commandTitle,
                  style: context.text.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Gap.xs),
                _StatusLine(text: _statusText(state)),
                VoiceOrb(
                  mode: _orbMode(state.status),
                  level: _level,
                  label: state.status == VoiceCommandStatus.listening
                      ? Strings.voiceStopListening
                      : Strings.commandTapToSpeak,
                  onTap: _micOff ? null : _onOrbTap,
                ),
                LiveTranscript(text: state.transcript),
                if (state.status == VoiceCommandStatus.listening &&
                    state.transcript.trim().isNotEmpty) ...[
                  const SizedBox(height: Gap.xs),
                  Text(
                    Strings.commandTapToStop,
                    style: context.text.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: Gap.m),
                AnimatedSize(
                  duration: Motion.medium,
                  curve: Motion.curve,
                  child: _showSuggestions(state)
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: Gap.m),
                          child: CommandSuggestions(
                            suggestions: Strings.commandSuggestions(dark: dark),
                            onSelected: _run,
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                CommandTextField(onSubmit: _run, enabled: !state.isBusy),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _showSuggestions(VoiceCommandState state) => switch (state.status) {
    VoiceCommandStatus.failed => true,
    VoiceCommandStatus.idle ||
    VoiceCommandStatus.listening => state.transcript.trim().isEmpty,
    _ => false,
  };

  String _statusText(VoiceCommandState state) => switch (state.status) {
    VoiceCommandStatus.listening => Strings.commandListening,
    VoiceCommandStatus.understanding => Strings.commandUnderstanding,
    VoiceCommandStatus.done => '${commandConfirmation(state.command!)}…',
    VoiceCommandStatus.failed => Strings.commandNotUnderstood,
    VoiceCommandStatus.idle =>
      _micOff ? Strings.commandMicOff : Strings.commandTapToSpeak,
  };

  static OrbMode _orbMode(VoiceCommandStatus status) => switch (status) {
    VoiceCommandStatus.listening => OrbMode.listening,
    VoiceCommandStatus.understanding => OrbMode.busy,
    VoiceCommandStatus.done => OrbMode.done,
    VoiceCommandStatus.idle || VoiceCommandStatus.failed => OrbMode.idle,
  };
}

/// "Listening…", "Understanding…", the success line or "Sorry…", sliding
/// in as it changes.
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Motion.fast,
      child: Text(
        text,
        key: ValueKey(text),
        textAlign: TextAlign.center,
        style: context.text.titleSmall?.copyWith(color: context.colors.primary),
      ),
    );
  }
}
