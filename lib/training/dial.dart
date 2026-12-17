import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Dial extends StatelessWidget {
  const Dial(
    this.seconds,
    this.change, {
    super.key,
    this.max = 600,
    this.stepSeconds = 1,
    this.progress,
  });
  final int seconds, max;
  final ValueChanged<int>? change;
  final int stepSeconds;
  final double? progress;
  @override
  Widget build(BuildContext context) {
    final fraction = (progress ?? (max == 0 ? 0 : seconds / max)).clamp(
      0.0,
      1.0,
    );
    final marks = max <= 600
        ? const ['0', '2:30', '5:00', '7:30', '10:00']
        : const ['0', '45m', '1h 30m', '2h 15m', '3h'];
    void step(int n) => change?.call((seconds + n * stepSeconds).clamp(0, max));
    return Column(
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (context, b) {
                  final r = b.maxWidth / 2;
                  void move(Offset pos) {
                    final v = pos - Offset(r, r);
                    if (v.distance < r * .42) return;
                    final angle = (math.atan2(v.dx, -v.dy) / (2 * math.pi)) % 1;
                    final raw = (angle * max).round();
                    var n = stepSeconds > 1
                        ? ((raw / stepSeconds).round() * stepSeconds).clamp(
                            0,
                            max,
                          )
                        : raw;
                    final current = progress ?? (max == 0 ? 0 : seconds / max);
                    if (current > .9 && n < max * .1) n = max;
                    if (current < .1 && n > max * .9) n = 0;
                    if (n != seconds) {
                      HapticFeedback.selectionClick();
                      change?.call(n);
                    }
                  }

                  return GestureDetector(
                    onPanStart: change == null
                        ? null
                        : (d) => move(d.localPosition),
                    onPanUpdate: change == null
                        ? null
                        : (d) => move(d.localPosition),
                    onTapUp: change == null
                        ? null
                        : (d) => move(d.localPosition),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: fraction, end: fraction),
                      duration: const Duration(milliseconds: 150),
                      curve: Curves.easeOutCubic,
                      builder: (context, animated, _) => CustomPaint(
                        painter: _Track(animated),
                        child: Center(
                          child: FittedBox(
                            child: Text(
                              max >= 3600
                                  ? '${seconds ~/ 3600}:${((seconds ~/ 60) % 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}'
                                  : '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, "0")}',
                              style: const TextStyle(
                                fontSize: 46,
                                fontWeight: FontWeight.bold,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (i, label) in marks.indexed)
                Text(
                  label,
                  style: TextStyle(
                    color: i == 0 || i == marks.length - 1
                        ? Colors.white70
                        : Colors.white38,
                    fontSize: 10,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ),
        if (change != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip:
                    'Restar ${stepSeconds == 60 ? 'un minuto' : '$stepSeconds segundos'}',
                onPressed: seconds > 0 ? () => step(-1) : null,
                icon: const Icon(Icons.remove),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Text('Intervalo'),
              ),
              IconButton(
                tooltip:
                    'Sumar ${stepSeconds == 60 ? 'un minuto' : '$stepSeconds segundos'}',
                onPressed: seconds < max ? () => step(1) : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
      ],
    );
  }
}

class _Track extends CustomPainter {
  const _Track(this.f);
  final double f;
  @override
  void paint(Canvas c, Size s) {
    final ring = (Offset.zero & s).deflate(14), a = 2 * math.pi * f;
    final radius = ring.width / 2;
    final center = ring.center;
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = Colors.white12;
    c.drawOval(ring, ink);
    if (f > 0) {
      // The comet fades behind its bright head, leaving a legible path of time.
      final tail = (f * math.pi * 2).clamp(0.0, math.pi * .34);
      if (tail > .01) {
        c.drawArc(
          ring,
          a - tail,
          tail,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 10
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)
            ..color = Colors.white.withValues(alpha: .33),
        );
      }
      c.drawArc(
        ring,
        -math.pi / 2,
        a,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = Colors.white,
      );
    }
    for (var i = 0; i < 60; i++) {
      final angle = -math.pi / 2 + math.pi * 2 * i / 60;
      final major = i % 15 == 0;
      final inner = radius - (major ? 13 : 7);
      final outer = radius - 2;
      final passed = i / 60 <= f;
      c.drawLine(
        center + Offset.fromDirection(angle, inner),
        center + Offset.fromDirection(angle, outer),
        Paint()
          ..color = passed ? Colors.white : Colors.white24
          ..strokeWidth = major ? 2 : 1,
      );
    }
    c.drawCircle(
      center + Offset.fromDirection(a - math.pi / 2, radius),
      8,
      Paint()..color = Colors.white,
    );
    c.drawCircle(
      center + Offset.fromDirection(a - math.pi / 2, radius),
      12,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: .34),
    );
  }

  @override
  bool shouldRepaint(_Track old) => old.f != f;
}
