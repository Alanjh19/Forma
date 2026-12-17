import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../history/store.dart';
import '../training/dial.dart';
import '../training/rest_picker.dart';
import 'controls.dart';

class ClockPage extends StatefulWidget {
  const ClockPage(this.store, {super.key});
  final Store store;
  @override
  State<ClockPage> createState() => _ClockPageState();
}

class _ClockPageState extends State<ClockPage> {
  static const maxWorkoutClockSeconds = 3 * 60 * 60;
  final watch = Stopwatch();
  Timer? timer;
  int length = 90;
  bool countDown = true, vibrate = true, done = false;
  final laps = <String>[];
  int get seconds => countDown
      ? (length - watch.elapsed.inSeconds).clamp(0, length)
      : watch.elapsed.inSeconds.clamp(0, maxWorkoutClockSeconds);
  double get progress => countDown
      ? (length == 0 ? 0 : (length - seconds) / length)
      : seconds / maxWorkoutClockSeconds;
  void reset() {
    timer?.cancel();
    watch.stop();
    watch.reset();
    done = false;
    laps.clear();
  }

  void toggle() {
    if (watch.isRunning) {
      watch.stop();
      timer?.cancel();
    } else {
      if (done) reset();
      watch.start();
      timer = Timer.periodic(const Duration(milliseconds: 200), (_) {
        if ((countDown && seconds == 0) ||
            (!countDown && seconds >= maxWorkoutClockSeconds)) {
          watch.stop();
          timer?.cancel();
          done = true;
          if (vibrate) HapticFeedback.heavyImpact();
        }
        setState(() {});
      });
    }
    setState(() {});
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: true, label: Text('Temporizador')),
          ButtonSegment(value: false, label: Text('Cronómetro')),
        ],
        selected: {countDown},
        onSelectionChanged: watch.elapsed == Duration.zero
            ? (v) => setState(() => countDown = v.first)
            : null,
      ),
      const SizedBox(height: 28),
      if (countDown)
        Dial(
          seconds,
          watch.elapsed == Duration.zero && !watch.isRunning
              ? (v) => setState(() => length = v)
              : null,
          max: maxWorkoutClockSeconds,
          stepSeconds: 60,
          progress: progress,
        )
      else
        Dial(seconds, null, max: maxWorkoutClockSeconds, progress: progress),
      if (done) const Center(child: Text('Tiempo cumplido')),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: countDown && length == 0 ? null : toggle,
        child: Text(
          watch.isRunning
              ? 'Pausar'
              : done
              ? 'Repetir'
              : watch.elapsed == Duration.zero
              ? 'Iniciar'
              : 'Reanudar',
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton(
        onPressed: () => setState(reset),
        child: const Text('Reiniciar'),
      ),
      if (!countDown && watch.isRunning)
        TextButton(
          onPressed: () => setState(() => laps.insert(0, clockLabel(seconds))),
          child: const Text('Marcar vuelta'),
        ),
      if (countDown)
        ListTile(
          title: const Text('Vibrar al terminar'),
          trailing: SquishSwitch(
            value: vibrate,
            onChanged: (v) => setState(() => vibrate = v),
          ),
        ),
      for (final (i, time) in laps.indexed)
        ListTile(
          title: Text('Vuelta ${laps.length - i}'),
          trailing: Text(time),
        ),
      const SizedBox(height: 22),
      Card(
        child: ListTile(
          title: const Text('Descanso entre series'),
          subtitle: const Text('Para nuevas rutinas'),
          trailing: Text(clockLabel(widget.store.defaultRest)),
          onTap: () async {
            await pickDuration(
              context,
              widget.store,
              widget.store.defaultRest,
              defaults: true,
            );
            if (mounted) setState(() {});
          },
        ),
      ),
    ],
  );
}

DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

class CalendarPage extends StatefulWidget {
  const CalendarPage(this.store, this.history, {super.key});
  final Store store;
  final VoidCallback history;
  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime selected = day(DateTime.now());
  @override
  Widget build(BuildContext context) {
    final entries = <DateTime, List<Map<String, dynamic>>>{};
    for (final s in widget.store.sessions) {
      final d = DateTime.tryParse(s['date'] ?? '')?.toLocal();
      if (d != null) (entries[day(d)] ??= []).add(s);
    }
    final today = day(DateTime.now());
    var cursor = entries.containsKey(today)
        ? today
        : today.subtract(const Duration(days: 1));
    var streak = 0;
    while (entries.containsKey(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    final first = DateTime.utc(selected.year, selected.month);
    final end = DateTime.utc(first.year, first.month + 1, 0);
    const months = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(
          '$streak ${streak == 1 ? "día" : "días"} de racha',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const Text('Guarda un entrenamiento para sumar el día.'),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Mes anterior',
                      onPressed: () => setState(
                        () => selected = DateTime.utc(
                          first.year,
                          first.month - 1,
                        ),
                      ),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Center(
                        child: Text('${months[first.month - 1]} ${first.year}'),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Mes siguiente',
                      onPressed: end.isBefore(today)
                          ? () => setState(
                              () => selected = DateTime.utc(
                                first.year,
                                first.month + 1,
                              ),
                            )
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                Row(
                  children: [
                    for (final l in 'LMXJVSD'.split(''))
                      Expanded(child: Center(child: Text(l))),
                  ],
                ),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 7,
                  children: [
                    for (int i = 1; i < first.weekday; i++) const SizedBox(),
                    for (int i = 1; i <= end.day; i++)
                      Builder(
                        builder: (_) {
                          final d = DateTime.utc(first.year, first.month, i),
                              hit = entries.containsKey(d);
                          return Semantics(
                            selected: selected == d,
                            label: hit ? 'Entrenamiento guardado' : null,
                            child: InkWell(
                              onTap: () => setState(() => selected = d),
                              customBorder: const CircleBorder(),
                              child: Container(
                                margin: const EdgeInsets.all(3),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: hit
                                      ? const Color(0xffffac55)
                                      : Colors.black,
                                  border: selected == d
                                      ? Border.all(
                                          color: Colors.white,
                                          width: 2,
                                        )
                                      : null,
                                ),
                                child: Text(
                                  '$i',
                                  style: TextStyle(
                                    color: hit ? Colors.black : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          '${selected.day} de ${months[selected.month - 1].toLowerCase()}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (!entries.containsKey(selected))
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Text('Sin entrenamientos guardados.'),
          ),
        for (final s in entries[selected] ?? <Map<String, dynamic>>[])
          Card(
            child: ExpansionTile(
              title: Text(s['name'] ?? s['title'] ?? 'Entrenamiento'),
              subtitle: Text(clockLabel(s['duration'] ?? 0)),
              children: [
                for (final r in s['exercises'] ?? [s])
                  ListTile(
                    title: Text(r['title'] ?? r['name'] ?? 'Serie'),
                    subtitle: Text(
                      "${r['reps'] ?? 0} rep · ${r['weight'] ?? 0} kg",
                    ),
                  ),
              ],
            ),
          ),
        OutlinedButton(
          onPressed: widget.history,
          child: const Text('Historial y estadísticas'),
        ),
      ],
    );
  }
}
