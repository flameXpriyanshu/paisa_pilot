import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/slow_notice.dart';

/// Shown in the sheet while ML Kit and/or the AI read the input.
///
/// A gradient ring spins around a gently pulsing sparkle, and the text
/// walks through what the AI is doing ("Finding the amount and date…"),
/// so the wait feels like progress. A slow first request (the server
/// waking up) adds a [SlowNotice].
class FillingInDetails extends StatefulWidget {
  const FillingInDetails({super.key});

  /// How long each step's text stays before the next one.
  static const stepTime = Duration(milliseconds: 1800);

  @override
  State<FillingInDetails> createState() => _FillingInDetailsState();
}

class _FillingInDetailsState extends State<FillingInDetails>
    with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  Timer? _steps;
  var _step = 0;

  List<String> get _messages => [
    Strings.fillingInDetails,
    Strings.findingAmount,
    Strings.pickingCategory,
    Strings.almostDone, // stays here until the answer arrives
  ];

  @override
  void initState() {
    super.initState();
    _steps = Timer.periodic(FillingInDetails.stepTime, (timer) {
      if (_step >= _messages.length - 1) {
        timer.cancel();
        return;
      }
      setState(() => _step++);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect "remove animations" in the phone's accessibility settings.
    if (MediaQuery.disableAnimationsOf(context)) {
      _spin.stop();
    } else if (!_spin.isAnimating) {
      unawaited(_spin.repeat());
    }
  }

  @override
  void dispose() {
    _steps?.cancel();
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 80,
            child: AnimatedBuilder(
              animation: _spin,
              builder: (context, sparkle) {
                final turn = _spin.value * 2 * math.pi;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: turn,
                      child: CustomPaint(
                        size: const Size.square(80),
                        painter: _RingPainter(
                          colors: AppColors.aiGradient.colors,
                          track: colors.surfaceContainerHighest,
                        ),
                      ),
                    ),
                    Transform.scale(
                      scale: 0.94 + 0.06 * (1 - math.cos(turn)) / 2,
                      child: sparkle,
                    ),
                  ],
                );
              },
              child: Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.aiGradient,
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: Gap.m),
          Semantics(
            liveRegion: true,
            child: AnimatedSwitcher(
              duration: Motion.medium,
              child: Text(
                _messages[_step],
                key: ValueKey(_step),
                textAlign: TextAlign.center,
                style: context.text.titleMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SlowNotice(),
        ],
      ),
    );
  }
}

/// A thin track with a gradient "comet" arc on top; rotating it makes the
/// spinner.
class _RingPainter extends CustomPainter {
  _RingPainter({required this.colors, required this.track});

  final List<Color> colors;
  final Color track;

  static const _stroke = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_stroke / 2);
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..color = track,
    );
    canvas.drawArc(
      rect,
      0,
      1.6 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          colors: [colors.first.withValues(alpha: 0), ...colors],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.track != track || old.colors != colors;
}
