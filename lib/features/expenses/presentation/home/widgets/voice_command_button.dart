import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../assistant/presentation/voice_command_flow.dart';

/// The voice assistant's mic, next to the avatar on Home: a round AI
/// gradient with a soft glow that pulses gently, so it reads as "talk to
/// me" without words.
///
/// The pulse stops when the phone asks for less motion; the tab bar mutes
/// its ticker while another tab is showing.
class VoiceCommandButton extends StatefulWidget {
  const VoiceCommandButton({super.key, this.onPressed});

  /// Defaults to opening the voice sheet.
  final VoidCallback? onPressed;

  static const size = 44.0;

  @override
  State<VoiceCommandButton> createState() => _VoiceCommandButtonState();
}

class _VoiceCommandButtonState extends State<VoiceCommandButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  static const _indigo = Color(0xFF6366F1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _pulse
        ..stop()
        ..value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: Strings.commandButton,
      child: Semantics(
        button: true,
        label: Strings.commandButton,
        excludeSemantics: true,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final t = Curves.easeInOut.transform(_pulse.value);
            return DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _indigo.withValues(alpha: 0.18 + 0.22 * t),
                    blurRadius: 8 + 10 * t,
                    spreadRadius: 1 + 3 * t,
                  ),
                ],
              ),
              child: child,
            );
          },
          child: Material(
            type: MaterialType.transparency,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: Ink(
              width: VoiceCommandButton.size,
              height: VoiceCommandButton.size,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.aiGradient,
              ),
              child: InkWell(
                onTap: widget.onPressed ?? () => openVoiceCommand(context),
                child: const Icon(Icons.mic_rounded, color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
