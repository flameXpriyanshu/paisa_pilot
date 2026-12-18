import 'package:flutter/material.dart';

import '../../features/settings/data/settings_repository.dart';
import '../di/injection.dart';
import '../strings.dart';
import '../theme/app_theme.dart';
import '../voice/voice_service.dart';
import 'app_snack_bar.dart';

/// A mic that types what you say into any text field. Put it in a field's
/// `suffixIcon`, or next to the field:
///
/// ```dart
/// TextField(
///   controller: controller,
///   decoration: InputDecoration(
///     suffixIcon: VoiceInputButton(controller: controller),
///   ),
/// )
/// ```
///
/// Tap to talk; it stops on a second tap or after a short silence. Words
/// appear live after any text already in the field, with the cursor at the
/// end. [onFinal] then gets the field's full text, e.g. to send it.
///
/// Renders nothing when no [VoiceService] is registered (widget tests).
class VoiceInputButton extends StatefulWidget {
  const VoiceInputButton({
    super.key,
    required this.controller,
    this.onFinal,
    this.locale,
  });

  final TextEditingController controller;

  /// Called once with the field's full text when the user finishes talking
  /// and something was heard.
  final ValueChanged<String>? onFinal;

  /// "hi-IN" or "en-IN"; null uses the language chosen in Settings (Hindi
  /// by default).
  final String? locale;

  @override
  State<VoiceInputButton> createState() => _VoiceInputButtonState();
}

class _VoiceInputButtonState extends State<VoiceInputButton>
    with SingleTickerProviderStateMixin {
  // Created in initState, not lazily: a lazy one would first be built in
  // dispose(), when looking up the ticker is no longer allowed.
  late final AnimationController _pulse;
  bool _listening = false;
  bool _starting = false;

  /// Bumped for every new session, so a late result from an older one (or
  /// one that ends after this widget is gone) is ignored.
  int _session = 0;

  /// The field's text when listening started; speech is added after it.
  String _before = '';

  /// The text this button last put in the field. Anything else appearing
  /// there while listening means someone else changed it.
  String? _written;

  VoiceService get _voice => getIt<VoiceService>();

  String get _locale {
    final chosen = widget.locale;
    if (chosen != null) return chosen;
    return getIt.isRegistered<SettingsRepository>()
        ? getIt<SettingsRepository>().voiceLocale
        : SettingsRepository.hindi;
  }

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    widget.controller.addListener(_onFieldChanged);
  }

  @override
  void didUpdateWidget(VoiceInputButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onFieldChanged);
      widget.controller.addListener(_onFieldChanged);
    }
  }

  /// Send tapped while listening (the field is cleared or sent) or the user
  /// typed over it: stop at once and drop any late words, so the question
  /// isn't typed back in or sent twice.
  void _onFieldChanged() {
    if (!_listening || widget.controller.text == _written) return;
    _session++;
    _setListening(false);
    _voice.stopListening();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onFieldChanged);
    _session++;
    if (_listening) _voice.stopListening();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_listening) {
      // Keep the session: the final result arrives just after stopping.
      _setListening(false);
      await _voice.stopListening();
      return;
    }
    if (_starting) return; // a double tap while the permission dialog opens
    _starting = true;
    final ready = await _voice.initSpeech();
    _starting = false;
    if (!mounted) return;
    if (!ready) {
      showAppSnackBar(Strings.voiceUnavailable, icon: Icons.mic_off_rounded);
      return;
    }
    final session = ++_session;
    _before = widget.controller.text.trimRight();
    _written = widget.controller.text;
    _setListening(true);
    await _voice.startListening(
      locale: _locale,
      onResult: (text, isFinal) {
        if (mounted && session == _session) _onResult(text, isFinal);
      },
      onDone: () {
        if (mounted && session == _session) _setListening(false);
      },
    );
  }

  void _onResult(String words, bool isFinal) {
    final heard = words.trim();
    final text = [_before, heard].where((part) => part.isNotEmpty).join(' ');
    _written = text;
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    if (!isFinal) return;
    _setListening(false);
    // Read at call time: the parent may have rebuilt with a new callback
    // (e.g. Send became enabled) while the user was talking.
    if (heard.isNotEmpty) widget.onFinal?.call(text);
  }

  void _setListening(bool listening) {
    if (_listening == listening) return;
    setState(() => _listening = listening);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (listening && !reduceMotion) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!getIt.isRegistered<VoiceService>()) return const SizedBox.shrink();
    final String tooltip;
    if (_listening) {
      tooltip = Strings.voiceStopListening;
    } else if (_locale == SettingsRepository.english) {
      tooltip = Strings.voiceSpeakEnglish;
    } else {
      tooltip = Strings.voiceSpeakHindi;
    }
    return IconButton(
      tooltip: tooltip,
      onPressed: _toggle,
      icon: AnimatedSwitcher(
        duration: Motion.fast,
        child: _listening
            ? _ListeningMic(key: const ValueKey('listening'), pulse: _pulse)
            : Icon(
                Icons.mic_none_rounded,
                key: const ValueKey('idle'),
                color: context.colors.onSurfaceVariant,
              ),
      ),
    );
  }
}

/// A red "recording" dot with a white mic and a soft halo that breathes,
/// so it is obvious the phone is listening.
class _ListeningMic extends StatelessWidget {
  const _ListeningMic({super.key, required this.pulse});

  final Animation<double> pulse;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(pulse.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.error.withValues(alpha: 0.45 - 0.3 * t),
                blurRadius: 4 + 8 * t,
                spreadRadius: 1 + 5 * t,
              ),
            ],
          ),
          child: child,
        );
      },
      child: const DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.error,
        ),
        child: SizedBox.square(
          dimension: 30,
          child: Icon(Icons.mic_rounded, color: Colors.white, size: 18),
        ),
      ),
    );
  }
}
