import 'stats.dart';
import '../ui/design.dart';

import 'package:flutter/material.dart';

import 'store.dart';

class History extends StatelessWidget {
  const History(this.store, {this.onRepeat, super.key});
  final Store store;
  final ValueChanged<Map<String, dynamic>>? onRepeat;
  @override
  Widget build(BuildContext context) {
    final items = store.sessions;
    final stats = TrainingStats(items);
    int repCount(Map<String, dynamic> s) {
      final rows = s['exercises'];
      if (rows is List) {
        return rows.fold<int>(
          0,
          (n, e) => n + ((e['reps'] as num?)?.toInt() ?? 0),
        );
      }
      return (s['reps'] as num?)?.toInt() ?? 0;
    }

    final reps = items.fold<int>(0, (n, s) => n + repCount(s));
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day - now.weekday + 1);
    final week = items.where((s) {
      final d = DateTime.tryParse(s['date'] as String? ?? '');
      return d != null && !d.isBefore(monday) && !d.isAfter(now);
    }).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Progreso')),
      body: items.isEmpty
          ? const Center(
              child: Text('Completa una sesión para ver tu progreso'),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      alignment: WrapAlignment.spaceAround,
                      children: [
                        _metric('Sesiones', '${items.length}'),
                        _metric('Repeticiones', '$reps'),
                        _metric('Esta semana', '$week'),
                      ],
                    ),
                  ),
                ),
                Glass(
                  radius: 22,
                  child: ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    title: const Text('Volumen acumulado'),
                    subtitle: Text(
                      '${stats.series} series · peso × repeticiones',
                    ),
                    trailing: Text(
                      kilos(stats.volume),
                      style: digits.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    children: [
                      const ListTile(title: Text('Peso máximo por ejercicio')),
                      if (stats.best.isEmpty)
                        const ListTile(
                          title: Text(
                            'Registra el peso de una serie para ver tus marcas.',
                          ),
                        ),
                      for (final entry in stats.best.entries)
                        ListTile(
                          title: Text(entry.key),
                          trailing: Text(kilos(entry.value)),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Actividad reciente',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                for (final s in items)
                  _WorkoutCard(
                    session: s,
                    repCount: repCount(s),
                    onRepeat: onRepeat,
                  ),
              ],
            ),
    );
  }

  Widget _metric(String label, String value) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
      Text(label),
    ],
  );
}

class _WorkoutCard extends StatelessWidget {
  const _WorkoutCard({
    required this.session,
    required this.repCount,
    this.onRepeat,
  });
  final Map<String, dynamic> session;
  final int repCount;
  final ValueChanged<Map<String, dynamic>>? onRepeat;
  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(session['date'] as String? ?? '');
    final rows = session['exercises'] as List? ?? const [];
    final legacy = session['id'] != null;
    final title =
        session['name'] as String? ??
        session['title'] as String? ??
        'Entrenamiento';
    final details = legacy
        ? '${session['reps']} repeticiones'
        : '${rows.length} series · $repCount rep. · ${_duration(session['duration'] as int? ?? 0)}';
    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.fitness_center),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '$details${date == null ? '' : ' · ${date.day}/${date.month}/${date.year}'}',
        ),
        children: [
          for (final row in rows)
            ListTile(
              dense: true,
              title: Text(
                '${row['title']} · serie ${row['set']}${row['plannedId'] != null && row['plannedId'] != row['id'] ? ' · alternativa' : ''}',
              ),
              trailing: Text(
                '${row['reps']} rep.${(row['weight'] as num? ?? 0) > 0 ? ' · ${row['weight']} kg' : ''}',
              ),
            ),
          if (onRepeat != null && (rows.isNotEmpty || session['id'] != null))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: () => onRepeat!(session),
                  icon: const Icon(Icons.replay),
                  label: const Text('Repetir entrenamiento'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _duration(int sec) => '${sec ~/ 60} min';
