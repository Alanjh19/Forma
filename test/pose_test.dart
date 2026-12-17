import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:forma/catalog/exercise.dart';
import 'package:forma/training/pose.dart';
import 'package:forma/training/overlay.dart';

const size = Size(400, 600);
Pose body({
  Offset shoulder = const Offset(100, 100),
  Offset hip = const Offset(100, 200),
  Offset knee = const Offset(100, 280),
  Offset ankle = const Offset(100, 360),
  Offset elbow = const Offset(100, 160),
  Offset wrist = const Offset(100, 220),
  double confidence = 1,
}) {
  final points = [shoulder, elbow, wrist, hip, knee, ankle];
  return Pose(
    landmarks: {
      for (final (i, j) in sides.first.indexed)
        j: PoseLandmark(
          type: j,
          x: points[i].dx,
          y: points[i].dy,
          z: 0,
          likelihood: confidence,
        ),
    },
  );
}

Reading stable(Coach c, Pose p) {
  Reading? counted;
  late Reading result;
  for (var i = 0; i < 30; i++) {
    result = c.read(p, size);
    if (result.counted) counted = result;
  }
  return counted ?? result;
}

var time = Duration.zero;
Coach coach(Exercise exercise) =>
    Coach(exercise, elapsed: () => time += const Duration(milliseconds: 50));
void main() {
  test('Flexión horizontal completa cuenta una sola vez', () {
    final c = coach(Exercise.push);
    final up = body(hip: const Offset(200, 100), ankle: const Offset(350, 100));
    final down = body(
      hip: const Offset(200, 100),
      ankle: const Offset(350, 100),
      elbow: const Offset(160, 100),
      wrist: const Offset(160, 160),
    );
    stable(c, up);
    stable(c, down);
    stable(c, up);
    stable(c, up);
    expect(c.counter.reps, 1);
  });

  test('Una pausa de la señal invalida una repetición parcial', () {
    final c = coach(Exercise.squat);
    stable(c, body());
    stable(
      c,
      body(knee: const Offset(180, 200), ankle: const Offset(180, 280)),
    );
    time += const Duration(seconds: 2);
    stable(c, body());
    expect(c.counter.reps, 0);
  });
  test('No confunde un curl de pie con una flexión', () {
    final c = coach(Exercise.push);
    expect(stable(c, body()).accepted, isFalse);
    stable(c, body(wrist: const Offset(135, 120)));
    stable(c, body());
    expect(c.counter.reps, 0);
  });
  test('Señala el punto que falta', () {
    final c = coach(Exercise.curl);
    expect(
      c.read(body(wrist: const Offset(500, 300)), size).message,
      contains('muñeca'),
    );
  });

  test(
    'El marcador se dibuja verde o rojo en la articulación proyectada',
    () async {
      final c = coach(Exercise.curl);
      for (final alert in [false, true]) {
        final pose = body(
          elbow: alert ? const Offset(180, 150) : const Offset(100, 160),
        );
        c.reset();
        final reading = stable(c, pose);
        final recorder = PictureRecorder();
        JointOverlay(reading, size, true).paint(Canvas(recorder), size);
        final picture = recorder.endRecording();
        final image = await picture.toImage(400, 600);
        final bytes = (await image.toByteData())!;
        final x = alert ? 220 : 306;
        final y = alert ? 150 : 160;
        final offset = (y * 400 + x) * 4;
        final pixel = Color.fromARGB(
          bytes.getUint8(offset + 3),
          bytes.getUint8(offset),
          bytes.getUint8(offset + 1),
          bytes.getUint8(offset + 2),
        );
        expect(pixel, alert ? adjust : good);
        image.dispose();
        picture.dispose();
      }
    },
  );

  test('Frontal espejada y trasera directa', () {
    expect(
      project(const Offset(100, 120), size, size / 2, true),
      const Offset(150, 60),
    );
    expect(
      project(const Offset(100, 120), size, size / 2, false),
      const Offset(50, 60),
    );
  });
  test('Sentadilla completa y pérdida de señal', () {
    final c = coach(Exercise.squat);
    final bent = body(
      knee: const Offset(180, 200),
      ankle: const Offset(180, 280),
    );
    expect(stable(c, body()).accepted, isTrue);
    stable(c, bent);
    expect(stable(c, body()).counted, isTrue);
    stable(c, bent);
    expect(c.read(body(confidence: .2), size).points, isEmpty);
    expect(stable(c, body()).counted, isFalse);
    expect(c.counter.reps, 1);
  });
  test('Desviación de torso persistente', () {
    final c = coach(Exercise.squat);
    final p = body(shoulder: const Offset(200, 180));
    expect(c.read(p, size).warning, isNull);
    expect(stable(c, p).warning, Part.shoulder);
    expect(c.read(null, size).warning, isNull);
  });
  test('Curl con desplazamiento de codo', () {
    final c = coach(Exercise.curl);
    expect(stable(c, body(elbow: const Offset(180, 150))).warning, Part.elbow);
    c.reset();
    expect(stable(c, body()).accepted, isTrue);
    stable(c, body(wrist: const Offset(135, 120)));
    expect(stable(c, body()).counted, isTrue);
  });
  test('Flexión con cadera fuera de línea', () {
    final c = coach(Exercise.push);
    expect(stable(c, body(hip: const Offset(200, 200))).warning, Part.hip);
    c.reset();
    expect(
      stable(
        c,
        body(hip: const Offset(200, 100), ankle: const Offset(350, 100)),
      ).accepted,
      isTrue,
    );
  });
}
