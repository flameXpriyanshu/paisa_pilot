import 'package:flutter/material.dart';

import '../di/injection.dart';
import '../strings.dart';
import '../theme/app_theme.dart';
import '../voice/voice_service.dart';

/// A speaker icon that reads [text] aloud; it turns into a stop icon while
/// speaking. Markdown in [text] is fine: the voice service strips it.
///
/// Renders nothing when no [VoiceService] is registered (widget tests).
class SpeakButton extends StatefulWidget {
  const SpeakButton({
    super.key,
    required this.text,
    this.locale,
    this.iconSize = 20,
  });

  final String text;

  /// "hi-IN" or "en-IN"; null uses the language chosen in Settings.
  final String? locale;

  final double iconSize;

  @override
  State<SpeakButton> createState() => _SpeakButtonState();
}

class _SpeakButtonState extends State<SpeakButton> {
  /// The button whose text is playing. Shared, so starting one answer turns
  /// the previous answer's stop icon back into a speaker.
  static final _playing = ValueNotifier<Object?>(null);

  bool get _isPlaying => identical(_playing.value, this);

  @override
  void initState() {
    super.initState();
    _playing.addListener(_rebuild);
  }

  @override
  void dispose() {
    _playing.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _toggle() async {
    final voice = getIt<VoiceService>();
    if (_isPlaying) {
      _playing.value = null;
      await voice.stopSpeaking();
      return;
    }
    _playing.value = this;
    await voice.speak(widget.text, locale: widget.locale);
    if (_isPlaying) _playing.value = null;
  }

  @override
  Widget build(BuildContext context) {
    if (!getIt.isRegistered<VoiceService>()) return const SizedBox.shrink();
    final playing = _isPlaying;
    return IconButton(
      tooltip: playing ? Strings.voiceStopReading : Strings.voiceReadAloud,
      iconSize: widget.iconSize,
      visualDensity: VisualDensity.compact,
      color: playing ? context.colors.primary : context.colors.onSurfaceVariant,
      onPressed: _toggle,
      icon: AnimatedSwitcher(
        duration: Motion.fast,
        child: Icon(
          playing ? Icons.stop_circle_outlined : Icons.volume_up_outlined,
          key: ValueKey(playing),
        ),
      ),
    );
  }
}
