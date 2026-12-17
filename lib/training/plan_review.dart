import '../ui/controls.dart';

import 'package:flutter/material.dart';

import '../catalog/entry.dart';
import '../history/store.dart';
import 'rest_picker.dart';

typedef PlanSettings = ({
  int sets,
  String reps,
  int rest,
  bool changeExercises,
});

Future<PlanSettings?> reviewPlan(
  BuildContext context,
  List<Entry> exercises,
  Store store,
  PlanSettings initial,
) => showDialog<PlanSettings>(
  context: context,
  builder: (_) =>
      _PlanReviewDialog(exercises: exercises, store: store, initial: initial),
);

class _PlanReviewDialog extends StatefulWidget {
  const _PlanReviewDialog({
    required this.exercises,
    required this.store,
    required this.initial,
  });
  final List<Entry> exercises;
  final Store store;
  final PlanSettings initial;

  @override
  State<_PlanReviewDialog> createState() => _PlanReviewDialogState();
}

class _PlanReviewDialogState extends State<_PlanReviewDialog> {
  late bool before = widget.store.db.getBool("rest.before") ?? false;
  late final sets = TextEditingController(text: '${widget.initial.sets}');
  late final reps = TextEditingController(text: widget.initial.reps);
  late final rest = TextEditingController(text: '${widget.initial.rest}');

  PlanSettings result({required bool changeExercises}) => (
    sets: int.tryParse(sets.text.trim())?.clamp(1, 10) ?? widget.initial.sets,
    reps: reps.text.trim().isEmpty ? 'Libre' : reps.text.trim(),
    rest: (int.tryParse(rest.text) ?? widget.initial.rest).clamp(0, 600),
    changeExercises: changeExercises,
  );

  @override
  void dispose() {
    sets.dispose();
    reps.dispose();
    rest.dispose();
    super.dispose();
  }

  void start() {
    final setCount = int.tryParse(sets.text.trim());
    if (setCount == null || setCount < 1 || setCount > 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Las series deben estar entre 1 y 10.')),
      );
      return;
    }
    widget.store.db.setBool("rest.before", before);
    Navigator.pop(context, result(changeExercises: false));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Revisa tu entrenamiento'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ValueListenableBuilder(
          valueListenable: sets,
          builder: (_, v, child) {
            final total = widget.exercises.length * (int.tryParse(v.text) ?? 1);
            return ValueListenableBuilder(
              valueListenable: rest,
              builder: (_, r, child) => Text(
                '$total series en total · ${clockLabel((total - 1 + (before ? 1 : 0)) * (int.tryParse(r.text) ?? 0))} de descanso',
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < widget.exercises.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: CircleAvatar(
              radius: 15,
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              child: Text('${i + 1}'),
            ),
            title: Text(widget.exercises[i].title),
            subtitle: Text(widget.exercises[i].group),
          ),
        const Divider(height: 20),
        Targets(sets, reps),
        RestField(rest, widget.store),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Descansar antes de empezar'),
          trailing: SquishSwitch(
            value: before,
            onChanged: (v) => setState(() => before = v),
          ),
        ),
      ],
    ),
    actionsOverflowButtonSpacing: 12,
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, result(changeExercises: true)),
        child: const Text('Editar selección'),
      ),
      FilledButton.icon(
        onPressed: start,
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text('Empezar'),
      ),
    ],
  );
}
