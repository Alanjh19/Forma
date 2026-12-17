import 'package:flutter/material.dart';

import 'pose.dart';

const good = Color(0xff40f59b), adjust = Color(0xffff4659);

class JointOverlay extends CustomPainter {
  JointOverlay(this.reading, this.input, this.mirror);
  final Reading reading;
  final Size input;
  final bool mirror;
  @override
  void paint(Canvas canvas, Size size) {
    const s = Part.shoulder,
        e = Part.elbow,
        w = Part.wrist,
        h = Part.hip,
        k = Part.knee,
        a = Part.ankle;
    final points = reading.points.map(
      (part, p) => MapEntry(part, project(p, input, size, mirror)),
    );
    final paint = Paint()..strokeCap = StrokeCap.round;
    final base = reading.accepted ? good : Colors.white;
    for (final (u, v) in [
      (s, e),
      (e, w),
      (s, h),
      (h, k),
      (k, a),
      if (!points.containsKey(k)) (h, a),
    ]) {
      if (points[u] == null || points[v] == null) continue;
      canvas.drawLine(
        points[u]!,
        points[v]!,
        paint
          ..color = Colors.black54
          ..strokeWidth = 5,
      );
      canvas.drawLine(
        points[u]!,
        points[v]!,
        paint
          ..color = base
          ..strokeWidth = 2,
      );
    }
    points.forEach((part, p) {
      final alert = reading.warning == part;
      final width = alert ? 21.0 : 13.0;
      final r = Rect.fromCenter(center: p, width: width, height: width);
      canvas.drawRect(
        r.inflate(2),
        paint
          ..style = PaintingStyle.fill
          ..color = Colors.black54,
      );
      canvas.drawRect(
        r,
        paint
          ..style = PaintingStyle.stroke
          ..color = alert ? adjust : base
          ..strokeWidth = 3,
      );
      if (alert) {
        canvas.drawLine(r.topLeft, r.bottomRight, paint);
        canvas.drawLine(r.topRight, r.bottomLeft, paint);
      }
    });
  }

  @override
  bool shouldRepaint(JointOverlay old) =>
      old.reading != reading || old.input != input || old.mirror != mirror;
}
