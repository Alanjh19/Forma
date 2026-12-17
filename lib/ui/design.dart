import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

const panel = Color(0xff000000);
const frost = Color(0xff000000);
const muted = Color(0xffb4b4b8);
const digits = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);
ThemeData formaTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Colors.grey,
        brightness: Brightness.dark,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ).copyWith(
        primary: Colors.white,
        onPrimary: Colors.black,
        surface: Colors.black,
        surfaceContainer: panel,
        secondaryContainer: frost,
        onSecondaryContainer: Colors.white,
        surfaceTint: Colors.transparent,
      );
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(22)),
  );
  final style = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(48, 50)),
    shape: const WidgetStatePropertyAll(StadiumBorder()),
    textStyle: const WidgetStatePropertyAll(
      TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    ),
    animationDuration: const Duration(milliseconds: 165),
    backgroundBuilder: (context, states, child) =>
        states.contains(WidgetState.disabled) ||
            (!states.contains(WidgetState.pressed) &&
                !states.contains(WidgetState.focused) &&
                context.widget is IconButton)
        ? (child ?? const SizedBox.shrink())
        : GlowButtonFrame(
            active:
                states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.focused) ||
                states.contains(WidgetState.hovered),
            child: AnimatedScale(
              duration: motion(context, 145),
              curve: Curves.easeOutCubic,
              scale: states.contains(WidgetState.pressed) ? .965 : 1,
              child: child,
            ),
          ),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -.7,
      ),
    ),
    cardTheme: const CardThemeData(
      color: panel,
      elevation: 0,
      margin: EdgeInsets.symmetric(vertical: 6),
      shape: shape,
    ),
    filledButtonTheme: FilledButtonThemeData(style: style),
    outlinedButtonTheme: OutlinedButtonThemeData(style: style),
    textButtonTheme: TextButtonThemeData(style: style),
    iconButtonTheme: IconButtonThemeData(
      style: style.copyWith(
        minimumSize: const WidgetStatePropertyAll(Size.square(48)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.black,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.white38),
      ),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: panel, shape: shape),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: panel,
      showDragHandle: false,
    ),
  );
}

class GlowButtonFrame extends StatefulWidget {
  const GlowButtonFrame({required this.child, required this.active, super.key});
  final Widget child;
  final bool active;

  @override
  State<GlowButtonFrame> createState() => _GlowButtonFrameState();
}

class _GlowButtonFrameState extends State<GlowButtonFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 11500),
  );
  bool _reduceMotion = false;
  bool _tickerEnabled = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    if (_reduceMotion || !_tickerEnabled) {
      _glow.stop();
      if (_reduceMotion) _glow.value = .18;
    } else if (!_glow.isAnimating) {
      _glow.repeat();
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: GlowButtonRim(progress: _glow, active: widget.active),
    child: widget.child,
  );
}

class GlowButtonRim extends CustomPainter {
  GlowButtonRim({required this.progress, required this.active})
    : super(repaint: progress);
  final Animation<double> progress;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final radius = Radius.circular(size.height / 2);
    final rim = RRect.fromRectAndRadius(rect.deflate(1.25), radius);
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = active ? 2 : 1
      ..color = Colors.white24;
    canvas.drawRRect(rim, ink);
    final edge = (Path()..addRRect(rim)).computeMetrics().first;
    final length = edge.length;
    final head = progress.value * length;
    for (int i = 0; i < 24; i++) {
      final start = (head - length * .3 * (24 - i) / 24) % length;
      final end = start + length * .3 / 24 + .45;
      ink.color = Colors.white.withValues(alpha: (i + 1) / (active ? 24 : 58));
      canvas.drawPath(edge.extractPath(start, end), ink);
      if (end > length) canvas.drawPath(edge.extractPath(0, end - length), ink);
    }
    final point = edge.getTangentForOffset(head)?.position;
    if (point != null) {
      canvas.drawCircle(
        point,
        active ? 4 : 1.8,
        Paint()
          ..color = Colors.white60
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawCircle(
        point,
        active ? 2 : .85,
        Paint()..color = active ? Colors.white : Colors.white54,
      );
    }
  }

  @override
  bool shouldRepaint(covariant GlowButtonRim oldDelegate) =>
      oldDelegate.active != active || oldDelegate.progress != progress;
}

Duration motion(BuildContext context, int ms) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: ms);

extension Entrance on Widget {
  Widget enter(BuildContext c, [int delay = 0]) =>
      MediaQuery.disableAnimationsOf(c)
      ? this
      : animate(delay: delay.ms)
            .fadeIn(duration: 250.ms)
            .slideY(
              begin: .05,
              end: 0,
              curve: Curves.easeOutCubic,
              duration: 320.ms,
            );
}

class Glass extends StatefulWidget {
  const Glass({
    required this.child,
    this.radius = 28,
    this.strong = false,
    super.key,
  });
  final Widget child;
  final double radius;
  final bool strong;
  @override
  State<Glass> createState() => _GlassState();
}

class _GlassState extends State<Glass> {
  Alignment? touch;
  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.radius);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: widget.strong ? 27 : 18,
          sigmaY: widget.strong ? 27 : 18,
        ),
        child: Listener(
          onPointerDown: (e) {
            final size = context.size!;
            setState(
              () => touch = Alignment(
                e.localPosition.dx * 2 / size.width - 1,
                e.localPosition.dy * 2 / size.height - 1,
              ),
            );
          },
          onPointerCancel: (_) => setState(() => touch = null),
          onPointerUp: (_) => setState(() => touch = null),
          child: AnimatedContainer(
            duration: motion(context, 190),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: Colors.white.withValues(
                  alpha: widget.strong ? .48 : .24,
                ),
                width: widget.strong ? 1.15 : .8,
              ),
              color: touch == null ? Colors.black : const Color(0xff181818),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
