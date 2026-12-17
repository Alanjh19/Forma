class TrainingStats {
  double volume = 0;
  final best = <String, double>{};
  int series = 0;
  TrainingStats(List<Map<String, dynamic>> sessions) {
    for (final session in sessions) {
      for (final row in session['exercises'] as List? ?? [session]) {
        final weight = (row['weight'] as num? ?? 0).toDouble();
        final reps = (row['reps'] as num? ?? 0).toInt();
        if (reps <= 0) continue;
        series++;
        if (weight <= 0 || !weight.isFinite) continue;
        final title = row['title'] as String? ?? 'Ejercicio';
        volume += weight * reps;
        if (weight > (best[title] ?? 0)) best[title] = weight;
      }
    }
  }
}

String kilos(double n) => '${n.toStringAsFixed(n % 1 == 0 ? 0 : 1)} kg';
