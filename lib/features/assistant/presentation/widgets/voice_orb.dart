import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// What the orb shows in its centre.
enum OrbMode { idle, listening, busy, done }

/// The big glowing circle in the voice sheet. While listening, soft rings
/// around it swell with the microphone [level], so the user can see they
/// are being heard; it breathes gently while waiting.
///
/// Tap it to start or stop listening.
class VoiceOrb extends StatefulWidget {
  const VoiceOrb({
    super.key,
    required this.mode,
    required this.level,
    required this.onTap,
    required this.label,
  });

  static const coreSize = 112.0;
  static const boxSize = 212.0;

  final OrbMode mode;

  /// Microphone loudness, 0-1.
  final ValueListenable<double> level;
  final VoidCallback? onTap;

  /// Read by screen readers ("Stop listening", "Tap the mic and speak").
  final String label;

  @override
  State<VoiceOrb> createState() => _VoiceOrbState();
}

class _VoiceOrbState extends State<VoiceOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBreath();
  }

  @override
  void didUpdateWidget(VoiceOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncBreath();
  }

  /// Breathes while listening or waiting; still when busy, done, or when
  /// the phone asks for less motion.
  void _syncBreath() {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animate =
        !reduceMotion &&
        (widget.mode == OrbMode.listening || widget.mode == OrbMode.idle);
    if (animate && !_breath.isAnimating) {
      _breath.repeat(reverse: true);
    } else if (!animate && _breath.isAnimating) {
      _breath.stop();
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final listening = widget.mode == OrbMode.listening;
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox.square(
          dimension: VoiceOrb.boxSize,
          // Only the orb repaints 30 times a second, not the whole sheet.
          child: RepaintBoundary(
            child: ValueListenableBuilder<double>(
              valueListenable: widget.level,
              builder: (context, level, _) => TweenAnimationBuilder<double>(
                // Smooths the jumpy mic readings into a soft swell.
                tween: Tween(end: listening ? level : 0),
                duration: const Duration(milliseconds: 140),
                builder: (context, smooth, _) => AnimatedBuilder(
                  animation: _breath,
                  builder: (context, _) => _OrbPaint(
                    mode: widget.mode,
                    level: smooth,
                    breath: Curves.easeInOut.transform(_breath.value),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The rings and the core for one frame.
class _OrbPaint extends StatelessWidget {
  const _OrbPaint({
    required this.mode,
    required this.level,
    required this.breath,
  });

  final OrbMode mode;
  final double level;
  final double breath;

  static const _teal = Color(0xFF14B8A6);
  static const _indigo = Color(0xFF6366F1);

  @override
  Widget build(BuildContext context) {
    final dark = context.theme.brightness == Brightness.dark;
    final energy = (level * 0.85 + breath * 0.15).clamp(0.0, 1.0);
    final listening = mode == OrbMode.listening;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none, // the glow may reach past the box
      children: [
        // Three halo rings, the outer ones fainter and reacting more.
        for (var ring = 3; ring >= 1; ring--)
          Transform.scale(
            scale:
                1 +
                ring *
                    (listening ? 0.08 + 0.12 * energy : 0.05 + 0.05 * breath),
            child: _Circle(
              size: VoiceOrb.coreSize,
              color: Color.lerp(_teal, _indigo, ring / 3)!.withValues(
                alpha:
                    (dark ? 0.16 : 0.12) / ring +
                    (listening ? 0.1 * energy : 0),
              ),
            ),
          ),
        // The core: the AI gradient with a glow that follows the voice.
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.aiGradient,
            boxShadow: [
              BoxShadow(
                color: _indigo.withValues(alpha: 0.35 + 0.3 * energy),
                blurRadius: 24 + 24 * energy,
                spreadRadius: 1 + 6 * energy,
              ),
            ],
          ),
          child: SizedBox.square(
            dimension: VoiceOrb.coreSize,
            child: Center(
              child: AnimatedSwitcher(
                duration: Motion.medium,
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: _centre(mode),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _centre(OrbMode mode) => switch (mode) {
    OrbMode.busy => const SizedBox.square(
      key: ValueKey('busy'),
      dimension: 44,
      child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
    ),
    OrbMode.done => const Icon(
      Icons.check_rounded,
      key: ValueKey('done'),
      color: Colors.white,
      size: 52,
    ),
    OrbMode.listening => const Icon(
      Icons.graphic_eq_rounded,
      key: ValueKey('listening'),
      color: Colors.white,
      size: 48,
    ),
    OrbMode.idle => const Icon(
      Icons.mic_rounded,
      key: ValueKey('idle'),
      color: Colors.white,
      size: 48,
    ),
  };
}

class _Circle extends StatelessWidget {
  const _Circle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    child: SizedBox.square(dimension: size),
  );
}
