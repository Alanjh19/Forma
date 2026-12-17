import 'dart:math';
import 'dart:ui';

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../catalog/exercise.dart';
import 'counter.dart';

typedef Joint = PoseLandmarkType;

enum Part { shoulder, elbow, wrist, hip, knee, ankle }

const sides = [
  [
    Joint.leftShoulder,
    Joint.leftElbow,
    Joint.leftWrist,
    Joint.leftHip,
    Joint.leftKnee,
    Joint.leftAnkle,
  ],
  [
    Joint.rightShoulder,
    Joint.rightElbow,
    Joint.rightWrist,
    Joint.rightHip,
    Joint.rightKnee,
    Joint.rightAnkle,
  ],
];

double angleAt(Offset a, Offset b, Offset c) =>
    acos(cos((a - b).direction - (c - b).direction)) * 180 / pi;

class Reading {
  const Reading(
    this.points,
    this.message, {
    this.warning,
    this.angle,
    this.counted = false,
  });
  final Map<Part, Offset> points;
  final String message;
  final Part? warning;
  final double? angle;
  final bool counted;
  bool get accepted => angle != null && warning == null;
}

class Coach {
  Coach(this.exercise, {Duration Function()? elapsed})
    : elapsed = elapsed ?? _clock,
      counter = Counter(exercise);
  static final _timer = Stopwatch()..start();
  static Duration _clock() => _timer.elapsed;
  final Duration Function() elapsed;
  Duration? lastFrame;
  final Exercise exercise;
  final Counter counter;
  final Map<Part, _PointOneEuro> _filters = {};
  int? side;
  int bad = 0;
  static const waiting = Reading(
    {},
    'Colócate de perfil y muestra todo el cuerpo',
  );
  Reading reset() {
    lastFrame = null;
    side = null;
    bad = 0;
    _filters.clear();
    counter.sample(null);
    return waiting;
  }

  Reading read(Pose? pose, Size size) {
    if (pose == null || size.isEmpty) return reset();
    final timestamp = elapsed();
    if (lastFrame != null && (timestamp - lastFrame!).inMilliseconds > 850) {
      reset();
    }
    lastFrame = timestamp;
    const s = Part.shoulder,
        e = Part.elbow,
        w = Part.wrist,
        h = Part.hip,
        k = Part.knee,
        a = Part.ankle;
    final requiredParts = switch (exercise) {
      Exercise.squat => [s, h, k, a],
      Exercise.curl => [s, e, w, h],
      Exercise.push => [s, e, w, h, a],
    };
    // Keep the same limb throughout a cycle. A lost side cancels a partial rep.
    final candidates = <Map<Part, Offset>>[];
    final scores = <double>[];
    for (final joints in sides) {
      final points = <Part, Offset>{};
      var score = 0.0;
      for (final part in requiredParts) {
        final p = pose.landmarks[joints[part.index]];
        if (p == null || p.likelihood < .75 || !p.likelihood.isFinite) continue;
        final xy = Offset(p.x, p.y);
        if (!size.contains(xy)) continue;
        points[part] = xy;
        score += p.likelihood;
      }
      candidates.add(points);
      scores.add(points.length == requiredParts.length ? score : 0);
    }
    side ??= scores.first >= scores.last ? 0 : 1;
    if (scores[side!] == 0) {
      final missing = requiredParts
          .where((part) => !candidates[side!].containsKey(part))
          .toList();
      reset();
      if (missing.length != 1) return waiting;
      const names = [
        'el hombro',
        'el codo',
        'la muñeca',
        'la cadera',
        'la rodilla',
        'el tobillo',
      ];
      return Reading({}, 'Muestra ${names[missing.single.index]} de perfil');
    }
    final p = Map<Part, Offset>.from(candidates[side!]);
    final torso = (p[s]! - p[h]!).distance;
    if (torso < size.shortestSide * .12) {
      reset();
      return const Reading({}, 'Acércate un poco a la cámara');
    }
    for (final pair in [(s, h), (e, s), (w, e), (k, h), (a, k), (a, h)]) {
      if (p.containsKey(pair.$1) &&
          p.containsKey(pair.$2) &&
          (p[pair.$1]! - p[pair.$2]!).distance < torso * .15) {
        return reset();
      }
    }
    final other = candidates[1 - side!][s];
    if (other != null && (other - p[s]!).distance > torso * .55) {
      reset();
      return const Reading({}, 'Gira de perfil para medir los ángulos');
    }
    // Smooth small landmark jumps before deriving angles or drawing the skeleton.
    final now = timestamp.inMicroseconds;
    p.updateAll((part, point) {
      return _filters
          .putIfAbsent(part, _PointOneEuro.new)
          .filter(point, size, now);
    });
    final lower = exercise == Exercise.squat;
    final angle = lower
        ? angleAt(p[h]!, p[k]!, p[a]!)
        : angleAt(p[s]!, p[e]!, p[w]!);
    // Broad 2D cues, independent of the flexion threshold used for counting.
    final (part, warning) = switch (exercise) {
      Exercise.squat when (p[h]!.dy - p[s]!.dy) / torso < .42 => (
        s,
        'Revisa la inclinación del torso',
      ),
      Exercise.curl when angleAt(p[e]!, p[s]!, p[h]!) > 32 => (
        e,
        'Mantén el codo cerca del torso',
      ),
      Exercise.push when angleAt(p[s]!, p[h]!, p[a]!) < 155 => (
        h,
        'Alinea hombro, cadera y tobillo',
      ),
      _ => (null, ''),
    };
    // A standing elbow bend is not a push-up, even when the hip is aligned.
    if (part == null &&
        exercise == Exercise.push &&
        (p[a]!.dx - p[s]!.dx).abs() < (p[a]!.dy - p[s]!.dy).abs()) {
      counter.sample(null);
      bad = 0;
      return Reading(p, 'Colócate de lado en posición de flexión');
    }
    if (part != null) {
      bad++;
      counter.stable = 0;
      if (bad < 3) return Reading(p, 'Comprobando posición…');
      counter.sample(null);
      return Reading(p, warning, warning: part, angle: angle);
    }
    bad = 0;
    final before = counter.reps;
    final cue = counter.sample(angle);
    return Reading(p, cue, angle: angle, counted: before != counter.reps);
  }
}

class _PointOneEuro {
  final _ScalarOneEuro _x = _ScalarOneEuro(minCutoff: 1.2, beta: .02);
  final _ScalarOneEuro _y = _ScalarOneEuro(minCutoff: 1.2, beta: .02);

  Offset filter(Offset point, Size size, int now) => Offset(
    _x.filter(point.dx / size.width, now) * size.width,
    _y.filter(point.dy / size.height, now) * size.height,
  );
}

class _ScalarOneEuro {
  _ScalarOneEuro({required this.minCutoff, required this.beta});
  final double minCutoff;
  final double beta;
  double? _value, _derivative;
  int? _time;

  double filter(double sample, int now) {
    if (_value == null || _time == null) {
      _value = sample;
      _derivative = 0;
      _time = now;
      return sample;
    }
    final dt = ((now - _time!) / Duration.microsecondsPerSecond).clamp(
      .001,
      .25,
    );
    final derivative = (sample - _value!) / dt;
    final filteredDerivative = _lowPass(
      _derivative ?? 0,
      derivative,
      _alpha(dt, 1),
    );
    final cutoff = minCutoff + beta * filteredDerivative.abs();
    _value = _lowPass(_value!, sample, _alpha(dt, cutoff));
    _derivative = filteredDerivative;
    _time = now;
    return _value!;
  }

  double _alpha(double dt, double cutoff) {
    final tau = 1 / (2 * pi * cutoff);
    return 1 / (1 + tau / dt);
  }

  double _lowPass(double previous, double sample, double alpha) =>
      alpha * sample + (1 - alpha) * previous;
}

Offset project(Offset p, Size input, Size view, bool mirror) {
  final x = p.dx / input.width;
  return Offset(
    (mirror ? 1 - x : x) * view.width,
    p.dy / input.height * view.height,
  );
}
