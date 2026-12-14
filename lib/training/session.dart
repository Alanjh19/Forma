import 'package:flutter/material.dart';

import '../catalog/entry.dart';
import '../history/store.dart';
import 'counter.dart';
import 'live_camera.dart';

class Session extends StatefulWidget {
  const Session(this.exercise, this.store, {super.key});
  final Entry exercise;
  final Store store;
  @override
  State<Session> createState() => _SessionState();
}

class _SessionState extends State<Session> {
  late final count = Counter(widget.exercise.tracker);
  bool manual = true, saving = false;
  String cue = 'Colócate de perfil';
  void receive(double? angle) {
    if (saving) return;
    final text = count.sample(angle);
    if (cue != text) setState(() => cue = text);
  }

  Future<void> finish() async {
    setState(() => saving = true);
    try {
      final ok = await widget.store.save(widget.exercise, count.reps, manual);
      if (!ok) throw StateError('save');
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => Scaffold(
            appBar: AppBar(title: const Text('Resumen')),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.exercise.title),
                  Text(
                    '${count.reps} repeticiones',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const Text('Sesión guardada en este dispositivo'),
                  FilledButton(
                    onPressed: () =>
                        Navigator.popUntil(context, (route) => route.isFirst),
                    child: const Text('Volver al inicio'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo guardar. Intenta de nuevo.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.exercise.title)),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (widget.exercise.tracker != null)
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Manual')),
                ButtonSegment(value: false, label: Text('Cámara')),
              ],
              selected: {manual},
              onSelectionChanged: count.reps > 0 || saving
                  ? null
                  : (v) => setState(() {
                      manual = v.first;
                      count.sample(null);
                    }),
            ),
          const SizedBox(height: 16),
          if (!manual) ...[
            SizedBox(
              height: MediaQuery.sizeOf(context).height * .39,
              child: LiveCamera(widget.exercise.tracker!, receive),
            ),
            Text(cue, textAlign: TextAlign.center),
            const Text(
              'Guía aproximada por ángulo. No evalúa toda la postura.',
              textAlign: TextAlign.center,
            ),
          ],
          Center(
            child: Text(
              '${count.reps}',
              style: Theme.of(context).textTheme.displayLarge,
            ),
          ),
          const Center(child: Text('repeticiones')),
          if (manual)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton.outlined(
                  onPressed: count.reps == 0 || saving
                      ? null
                      : () => setState(() => count.reps--),
                  icon: const Icon(Icons.remove),
                ),
                FilledButton.icon(
                  onPressed: saving ? null : () => setState(() => count.reps++),
                  icon: const Icon(Icons.add),
                  label: const Text('Repetición'),
                ),
              ],
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: count.reps > 0 && !saving ? finish : null,
            child: const Text('Finalizar y guardar'),
          ),
        ],
      ),
    ),
  );
}
