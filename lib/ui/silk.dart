import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';

class Silk extends StatefulWidget {
  const Silk(this.child, {super.key});
  final Widget child;
  @override
  State<Silk> createState() => _SilkState();
}

class _SilkState extends State<Silk> with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  final touch = ValueNotifier<Offset?>(null);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    final active =
        TickerMode.valuesOf(context).enabled &&
        (route == null || route.isCurrent) &&
        !MediaQuery.disableAnimationsOf(context);
    if (!active) {
      clock.stop();
      touch.value = null;
    } else if (!clock.isAnimating) {
      clock.repeat();
    }
  }

  @override
  void dispose() {
    clock.dispose();
    touch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (e) {
      if (clock.isAnimating) touch.value = e.localPosition;
    },
    onPointerMove: (e) {
      if (clock.isAnimating) touch.value = e.localPosition;
    },
    onPointerUp: (_) => touch.value = null,
    onPointerCancel: (_) => touch.value = null,
    child: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _Waves(clock, touch))),
        widget.child,
      ],
    ),
  );
}

class _Waves extends CustomPainter {
  _Waves(this.clock, this.touch)
    : super(repaint: Listenable.merge([clock, touch]));
  final Animation<double> clock;
  final ValueNotifier<Offset?> touch;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(Colors.black, BlendMode.src);
    if (size.isEmpty) return;
    final t = clock.value * 2 * math.pi, p = touch.value;
    // Native, low-cost port of the attached PatternWaves WebGL surface: a
    // fine wave mesh bends under the finger, without a GL context or textures.
    const gap = 15.0;
    final columns = (size.width / gap).ceil();
    final rows = (size.height / gap).ceil();
    final points = <Offset>[];
    final glints = <Offset>[];
    for (var row = 0; row <= rows; row++) {
      final baseY = row * gap;
      for (var col = 0; col <= columns; col++) {
        final baseX = col * gap;
        final phase = t + row * .13 + col * .055;
        var x = baseX + 2.2 * math.sin(phase * .7);
        var y =
            baseY + 3.8 * math.sin(phase) + 1.7 * math.cos(t * .7 + col * .12);
        var glow = 0.0;
        if (p case final finger?) {
          final distance = (Offset(x, y) - finger).distance;
          final influence = math.exp(-distance * distance / 4400);
          y += math.sin(distance / 15 - t * 2.1) * 10 * influence;
          x += (x - finger.dx) * .035 * influence;
          glow = influence;
        }
        points.add(Offset(x, y));
        if (glow > .72) glints.add(Offset(x, y));
      }
    }
    final fade = RadialGradient(
      center: Alignment.center,
      radius: .86,
      colors: [
        Colors.white.withValues(alpha: .27),
        Colors.white.withValues(alpha: .04),
        Colors.transparent,
      ],
      stops: const [0, .62, 1],
    ).createShader(Offset.zero & size);
    canvas.drawPoints(
      PointMode.points,
      points,
      Paint()
        ..shader = fade
        ..strokeWidth = 1.35
        ..strokeCap = StrokeCap.round,
    );
    if (glints.isNotEmpty) {
      canvas.drawPoints(
        PointMode.points,
        glints,
        Paint()
          ..color = Colors.white.withValues(alpha: .38)
          ..strokeWidth = 2.1
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_Waves old) => old.clock != clock;
}
