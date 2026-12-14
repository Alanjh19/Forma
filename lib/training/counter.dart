import '../catalog/exercise.dart';

enum Phase { ready, bend, extend }

class Counter {
  Counter(this.exercise);
  final Exercise? exercise;
  Phase phase = Phase.ready;
  int reps = 0;
  int stable = 0;
  String sample(double? angle) {
    final exercise = this.exercise;
    if (exercise == null) return "Modo manual";
    if (angle == null || !angle.isFinite) {
      phase = Phase.ready;
      stable = 0;
      return 'Colócate de perfil y muestra todo el cuerpo';
    }
    final reached = phase == Phase.bend
        ? angle <= exercise.limit
        : angle >= 155;
    stable = reached ? stable + 1 : 0;
    if (stable >= 3) {
      stable = 0;
      if (phase == Phase.extend) reps++;
      phase = phase == Phase.bend ? Phase.extend : Phase.bend;
    }
    return switch (phase) {
      Phase.ready => exercise.start,
      Phase.bend => exercise.middle,
      Phase.extend => exercise.end,
    };
  }
}
