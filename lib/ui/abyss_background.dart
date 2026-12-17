import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class AbyssBackground extends StatefulWidget {
  const AbyssBackground({required this.child, super.key});
  final Widget child;

  @override
  State<AbyssBackground> createState() => _AbyssBackgroundState();
}

class _AbyssBackgroundState extends State<AbyssBackground>
    with WidgetsBindingObserver {
  ui.FragmentProgram? program;
  Timer? animation;
  double time = 0;
  bool reduceMotion = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ui.FragmentProgram.fromAsset('shaders/abyss.frag').then((value) {
      if (mounted) setState(() => program = value);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduceMotion = MediaQuery.disableAnimationsOf(context);
    _syncAnimation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _syncAnimation();

  void _syncAnimation() {
    final shouldAnimate =
        mounted &&
        !reduceMotion &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (shouldAnimate && animation == null) {
      // A slow, low frequency redraw keeps the shader subtle and inexpensive.
      animation = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (mounted) setState(() => time += .1);
      });
    } else if (!shouldAnimate) {
      animation?.cancel();
      animation = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    animation?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(
        child: CustomPaint(
          painter: _AbyssPainter(program: program, time: time),
          child: const SizedBox.expand(),
        ),
      ),
      const IgnorePointer(child: ColoredBox(color: Color(0x88000000))),
      widget.child,
    ],
  );
}

class _AbyssPainter extends CustomPainter {
  const _AbyssPainter({required this.program, required this.time});
  final ui.FragmentProgram? program;
  final double time;

  static const colors = [
    [4 / 255, 5 / 255, 26 / 255, 1.0],
    [8 / 255, 25 / 255, 94 / 255, 1.0],
    [30 / 255, 92 / 255, 1.0, 1.0],
    [63 / 255, 216 / 255, 1.0, 1.0],
    [238 / 255, 241 / 255, 246 / 255, 1.0],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final shaderProgram = program;
    if (shaderProgram == null) {
      canvas.drawColor(const Color(0xff04051a), BlendMode.src);
      return;
    }
    final shader = shaderProgram.fragmentShader();
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, time);
    shader.setFloat(3, 0); // soft noise mode
    shader.setFloat(4, 1.15); // scale
    shader.setFloat(5, 2.6); // warp
    shader.setFloat(6, 1.35); // contrast
    shader.setFloat(7, 1); // bands
    shader.setFloat(8, 20); // rotation
    shader.setFloat(9, .04); // lift
    shader.setFloat(10, .5); // softness
    shader.setFloat(11, .16); // grain, kept low for text legibility
    shader.setFloat(12, .85); // vignette
    shader.setFloat(13, 27); // seed
    shader.setFloat(14, 1); // animate
    shader.setFloat(15, .12); // slow, visible background movement
    shader.setFloat(16, .028); // visible but restrained displacement
    shader.setFloat(17, 6); // wave detail
    var index = 18;
    for (final color in colors) {
      for (final channel in color) {
        shader.setFloat(index++, channel);
      }
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    shader.dispose();
  }

  @override
  bool shouldRepaint(covariant _AbyssPainter oldDelegate) =>
      oldDelegate.program != program || oldDelegate.time != time;
}
