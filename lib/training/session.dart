import 'rest_picker.dart';
import '../ui/design.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../catalog/entry.dart';
import '../history/store.dart';
import 'live_camera.dart';

class Session extends StatefulWidget {
  const Session(this.exercise, this.store, {super.key})
    : exercises = null,
      name = 'Sesión libre',
      plannedSets = 1,
      restSeconds = 90,
      targetReps = 'Libre';
  const Session.routine(
    this.exercises,
    this.store, {
    required this.name,
    this.plannedSets = 3,
    this.restSeconds = 90,
    this.targetReps = '8–12',
    super.key,
  }) : exercise = null;
  const Session.resume(this.store, {super.key})
    : exercise = null,
      exercises = null,
      name = 'Entrenamiento',
      plannedSets = 3,
      restSeconds = 90,
      targetReps = '8–12';
  final Entry? exercise;
  final List<Entry>? exercises;
  final Store store;
  final String name;
  final int plannedSets, restSeconds;
  final String targetReps;
  @override
  State<Session> createState() => _SessionState();
}

class _SessionState extends State<Session> {
  late List<Entry> exercises =
      widget.exercises ??
      (widget.exercise == null ? <Entry>[] : [widget.exercise!]);
  List<String> originalIds = [];
  int interval = 90;
  int exerciseIndex = 0,
      setNumber = 1,
      reps = 0,
      elapsed = 0,
      restLeft = 0,
      restDuration = 90;
  double weight = 0;
  bool manual = true, saving = false, restPaused = false;
  final weightText = TextEditingController(),
      repsText = TextEditingController();
  final records = <Map<String, dynamic>>[];
  Timer? sessionClock, restClock;
  DateTime? restEnd;
  DateTime? sessionStartedAt;
  late final AppLifecycleListener lifecycle;
  Entry get current => exercises[exerciseIndex];
  bool get restoring => widget.exercise == null && widget.exercises == null;
  Map<String, dynamic>? get savedDraft => widget.store.draft;
  String get sessionName =>
      restoring ? (savedDraft?['name'] as String? ?? widget.name) : widget.name;
  int get sets => widget.exercise != null
      ? 1
      : restoring
      ? (savedDraft?['plannedSets'] as int? ?? widget.plannedSets)
      : widget.plannedSets;
  String get target => widget.exercise != null
      ? 'Libre'
      : restoring
      ? (savedDraft?['targetReps'] as String? ?? widget.targetReps)
      : widget.targetReps;
  bool get allPlannedDone => records.length >= exercises.length * sets;
  @override
  void initState() {
    super.initState();
    unawaited(WakelockPlus.enable());
    lifecycle = AppLifecycleListener(
      onPause: _persistOnPause,
      onResume: _syncAfterResume,
    );
    restDuration = widget.exercise != null
        ? widget.store.defaultRest
        : widget.restSeconds.clamp(0, 600);
    initialize();
    sessionClock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && sessionStartedAt != null) {
        setState(
          () =>
              elapsed = DateTime.now().difference(sessionStartedAt!).inSeconds,
        );
      }
    });
  }

  Future<void> initialize() async {
    final saved = widget.store.draft;
    if (widget.exercises == null && widget.exercise == null && saved != null) {
      final catalog = await Entry.load();
      final byId = {for (final e in catalog) e.id: e};
      exercises = ((saved['ids'] as List?) ?? const [])
          .map((id) => byId[id])
          .whereType<Entry>()
          .toList();
      if (!mounted) return;
      if (exercises.isEmpty) {
        await widget.store.clearDraft();
        return;
      }
      originalIds =
          ((saved['originalIds'] as List?)?.cast<String>()) ??
          exercises.map((e) => e.id).toList();
      setState(() {
        exerciseIndex = (saved['exerciseIndex'] as int? ?? 0).clamp(
          0,
          exercises.length - 1,
        );
        setNumber = saved['setNumber'] as int? ?? 1;
        reps = saved['reps'] as int? ?? 0;
        weight = (saved['weight'] as num? ?? 0).toDouble();
        elapsed = saved['elapsed'] as int? ?? 0;
        restDuration = (saved['restDuration'] as int? ?? 90).clamp(0, 600);
        interval = saved['interval'] ?? restDuration;
        restLeft = saved['restLeft'] as int? ?? 0;
        restPaused = saved['restPaused'] as bool? ?? false;
        records.addAll(
          ((saved['records'] as List?) ?? const [])
              .cast<Map<String, dynamic>>(),
        );
        repsText.text = reps == 0 ? '' : '$reps';
        weightText.text = weight == 0 ? '' : '$weight';
        sessionStartedAt =
            DateTime.tryParse(saved['sessionStartedAt'] as String? ?? '') ??
            DateTime.now().subtract(Duration(seconds: elapsed));
        elapsed = math.max(
          elapsed,
          DateTime.now().difference(sessionStartedAt!).inSeconds,
        );
        final end = DateTime.tryParse(saved['restEnd'] as String? ?? '');
        if (!restPaused && end != null) {
          final left = (end.difference(DateTime.now()).inMilliseconds / 1000)
              .ceil()
              .clamp(0, 600);
          restLeft = left;
          restEnd = left > 0 ? end : null;
        } else if (!restPaused) {
          restEnd = null;
        }
      });
      if (restLeft > 0) {
        if (!restPaused) _runRestClock();
      }
    } else {
      originalIds = exercises.map((e) => e.id).toList();
      sessionStartedAt = DateTime.now();
      if (widget.exercises != null &&
          (widget.store.db.getBool("rest.before") ?? false) &&
          restDuration > 0) {
        beginRest();
        return;
      }
      await persistDraft();
    }
  }

  Future<void> persistDraft() async {
    if (exercises.isEmpty || saving) return;
    if (sessionStartedAt != null) {
      elapsed = DateTime.now().difference(sessionStartedAt!).inSeconds;
    }
    await widget.store.saveDraft({
      'name': sessionName,
      'ids': exercises.map((e) => e.id).toList(),
      'originalIds': originalIds,
      'exerciseIndex': exerciseIndex,
      'setNumber': setNumber,
      'reps': reps,
      'weight': weight,
      'elapsed': elapsed,
      'sessionStartedAt': sessionStartedAt?.toIso8601String(),
      'interval': interval,
      'restDuration': restDuration,
      'restLeft': restLeft,
      'restPaused': restPaused,
      'restEnd': restEnd?.toIso8601String(),
      'records': records,
      'plannedSets': sets,
      'targetReps': target,
    });
  }

  void _persistOnPause() {
    if (!mounted || sessionStartedAt == null || saving) return;
    elapsed = DateTime.now().difference(sessionStartedAt!).inSeconds;
    unawaited(persistDraft());
  }

  void _syncAfterResume() {
    if (!mounted) return;
    if (sessionStartedAt != null) {
      elapsed = DateTime.now().difference(sessionStartedAt!).inSeconds;
    }
    if (!restPaused && restEnd != null) {
      restLeft = (restEnd!.difference(DateTime.now()).inMilliseconds / 1000)
          .ceil()
          .clamp(0, 600);
      if (restLeft == 0) {
        restEnd = null;
        restClock?.cancel();
        unawaited(persistDraft());
      } else if (restClock?.isActive != true) {
        _runRestClock();
      }
    }
    setState(() {});
  }

  void beginRest() {
    restClock?.cancel();
    setState(() {
      restPaused = false;
      restEnd = DateTime.now().add(Duration(seconds: restDuration));
      interval = restDuration;
      restLeft = restDuration;
    });
    persistDraft();
    if (restDuration > 0) {
      _runRestClock();
    }
  }

  void _runRestClock() {
    restClock?.cancel();
    restClock = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(
        () => restLeft = math.max(
          0,
          (restEnd!.difference(DateTime.now()).inMilliseconds / 1000).ceil(),
        ),
      );
      if (restLeft == 0) {
        t.cancel();
        restEnd = null;
        HapticFeedback.mediumImpact();
        persistDraft();
      }
    });
  }

  void finishRest() {
    restClock?.cancel();
    setState(() {
      restLeft = 0;
      restEnd = null;
      restPaused = false;
    });
    persistDraft();
  }

  void adjust(int n) {
    setState(() {
      if (restLeft == 0) {
        restDuration = (restDuration + n).clamp(0, 600);
      } else {
        final next = (restLeft + n).clamp(0, 600);
        interval += next - restLeft;
        restLeft = next;
        restEnd = DateTime.now().add(Duration(seconds: restLeft));
        if (restLeft == 0) {
          restClock?.cancel();
          restEnd = null;
          restPaused = false;
        }
      }
    });
    persistDraft();
  }

  Future<void> pickRest() async {
    final editing = restLeft > 0;
    final resume = editing && !restPaused;
    if (resume) togglePause();
    final result = await pickDuration(
      context,
      widget.store,
      editing ? restLeft : restDuration,
      canStart: !editing,
    );
    if (!mounted) return;
    if (editing) {
      if (result != null) adjust(result.seconds - restLeft);
      if (resume && restLeft > 0) togglePause();
      return;
    }
    if (result == null) return;
    setState(() => restDuration = result.seconds);
    if (result.start) {
      beginRest();
    } else {
      await persistDraft();
    }
  }

  void togglePause() {
    if (!restPaused) {
      restClock?.cancel();
      setState(() => restPaused = true);
    } else {
      setState(() => restPaused = false);
      restEnd = DateTime.now().add(Duration(seconds: restLeft));
      _runRestClock();
    }
    persistDraft();
  }

  void log() {
    if (saving || allPlannedDone || restLeft > 0) return;
    final n = int.tryParse(repsText.text) ?? reps;
    if (n < 1) return;
    FocusManager.instance.primaryFocus?.unfocus();
    records.add({
      'id': current.id,
      'plannedId': originalIds[exerciseIndex],
      'title': current.title,
      'set': setNumber,
      'reps': n,
      'weight': weight,
    });
    HapticFeedback.lightImpact();
    if (setNumber < sets) {
      setState(() => setNumber++);
      reps = 0;
      repsText.clear();
      beginRest();
    } else if (exerciseIndex < exercises.length - 1) {
      setState(() {
        exerciseIndex++;
        setNumber = 1;
        reps = 0;
      });
      repsText.clear();
      weight = 0;
      weightText.clear();
      beginRest();
    } else {
      setState(() {});
    }
    persistDraft();
    if (restLeft == 0 && !allPlannedDone) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Serie registrada · $n repeticiones'),
          action: SnackBarAction(label: 'Deshacer', onPressed: undoLastSet),
        ),
      );
    }
  }

  Future<void> editWeight([Map<String, dynamic>? item]) async {
    final record = item ?? records.last;
    final form = GlobalKey<FormState>();
    double? kg;
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        actionsOverflowButtonSpacing: 12,
        scrollable: true,
        title: Text("${record['title']} · Serie ${record['set']}"),
        content: Form(
          key: form,
          child: TextFormField(
            initialValue: record['weight'].toString(),
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Peso usado (kg)'),
            validator: (v) {
              kg = double.tryParse((v ?? '').replaceAll(',', '.'));
              return kg != null && kg!.isFinite && kg! >= 0
                  ? null
                  : 'Introduce un peso válido';
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, kg);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      record['weight'] = result;
      if (record == records.last && current.id == record['id'] && reps == 0) {
        weight = result;
        weightText.text = '$result';
      }
    });
    await persistDraft();
  }

  void undoLastSet() {
    if (records.isEmpty) return;
    final last = records.removeLast();
    final index = records.length ~/ sets;
    if (index < 0) return;
    restClock?.cancel();
    setState(() {
      restPaused = false;
      exerciseIndex = index;
      setNumber = last['set'] as int;
      reps = last['reps'] as int;
      weight = (last['weight'] as num? ?? 0).toDouble();
      restLeft = 0;
      restEnd = null;
      repsText.text = '$reps';
      weightText.text = weight == 0 ? '' : '$weight';
    });
    persistDraft();
  }

  void cameraRep() {
    if (manual || saving || restLeft > 0 || allPlannedDone) return;
    setState(() {
      reps++;
      repsText.text = '$reps';
    });
    persistDraft();
  }

  Future<void> finish() async {
    if (saving || records.isEmpty) return;
    if (sessionStartedAt != null) {
      elapsed = DateTime.now().difference(sessionStartedAt!).inSeconds;
    }
    setState(() => saving = true);
    restClock?.cancel();
    final ok = await widget.store.saveWorkout(
      name: sessionName,
      exercises: records,
      duration: elapsed,
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No se pudo guardar')));
      return;
    }
    await widget.store.clearDraft();
    if (!mounted) return;
    sessionClock?.cancel();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            _Summary(name: sessionName, records: records, duration: elapsed),
      ),
    );
  }

  Future<void> confirmEnd() async {
    if (saving) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        actionsOverflowButtonSpacing: 12,
        title: const Text('¿Qué quieres hacer?'),
        content: Text(
          records.isEmpty
              ? 'La sesión todavía no tiene series registradas.'
              : 'Llevas ${records.length} series. Puedes guardar el avance y terminar o seguir entrenando.',
        ),
        actions: [
          if (records.isNotEmpty)
            TextButton.icon(
              onPressed: () => Navigator.pop(context, 'undo'),
              icon: const Icon(Icons.undo),
              label: const Text('Deshacer última serie'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'continue'),
            child: const Text('Seguir entrenando'),
          ),
          if (records.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(context, 'discard'),
              child: const Text('Descartar'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'save'),
            child: Text(
              records.isEmpty ? 'Descartar sesión' : 'Guardar y terminar',
            ),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'undo') {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      undoLastSet();
      return;
    }
    if (choice == 'save' && records.isNotEmpty) {
      await finish();
    } else if (choice == 'save' || choice == 'discard') {
      restClock?.cancel();
      sessionClock?.cancel();
      await widget.store.clearDraft();
      if (mounted) Navigator.pop(context);
    }
  }

  late final history = widget.store.sessions;
  Map? previousSet() {
    for (final workout in history) {
      final rows = (workout['exercises'] as List? ?? [workout])
          .whereType<Map>()
          .where((row) => row['id'] == current.id);
      if (rows.isNotEmpty) {
        return rows.where((row) => row['set'] == setNumber).firstOrNull ??
            rows.last;
      }
    }
    return null;
  }

  Future<void> replaceExercise() async {
    final catalog = await Entry.load();
    if (!mounted) return;
    final options = catalog
        .where((e) => e.group == current.group && e.id != current.id)
        .toList();
    final choice = await showModalBottomSheet<Entry>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Alternativas · ${current.group}',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            for (final e in options)
              ListTile(
                title: Text(e.title),
                subtitle: Text(e.group),
                trailing: const Icon(Icons.swap_horiz),
                onTap: () => Navigator.pop(ctx, e),
              ),
          ],
        ),
      ),
    );
    if (choice != null && mounted) {
      setState(() {
        exercises[exerciseIndex] = choice;
        reps = 0;
        repsText.clear();
        weight = 0;
        weightText.clear();
      });
      persistDraft();
    }
  }

  @override
  void dispose() {
    sessionClock?.cancel();
    restClock?.cancel();
    lifecycle.dispose();
    weightText.dispose();
    repsText.dispose();
    unawaited(WakelockPlus.disable());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (exercises.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (allPlannedDone) {
      return Scaffold(
        appBar: AppBar(title: const Text('Revisa tu sesión')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                sessionName,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text('${records.length} series completadas · ${_time(elapsed)}'),
              const SizedBox(height: 20),
              for (final record in records)
                Card(
                  child: ListTile(
                    title: Text("${record['title']} · Serie ${record['set']}"),
                    subtitle: Text(
                      "${record['reps']} rep · ${record['weight']} kg",
                    ),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: saving ? null : () => editWeight(record),
                  ),
                ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: saving ? null : undoLastSet,
                icon: const Icon(Icons.undo),
                label: const Text('Deshacer última serie'),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: saving ? null : finish,
            icon: const Icon(Icons.check_rounded),
            label: Text(saving ? 'Guardando…' : 'Guardar entrenamiento'),
          ),
        ),
      );
    }
    final previous = previousSet();
    final previousWeight = previous?['weight'];
    final theme = Theme.of(context), c = theme.colorScheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: restLeft > 0
          ? null
          : AppBar(
              backgroundColor: Colors.black,
              title: Text(sessionName),
              actions: [
                TextButton(
                  onPressed: confirmEnd,
                  child: const Text('Terminar'),
                ),
              ],
            ),
      bottomNavigationBar: restLeft > 0
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: FilledButton(
                  onPressed: allPlannedDone
                      ? finish
                      : reps > 0
                      ? log
                      : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(58),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    allPlannedDone
                        ? 'Guardar entrenamiento'
                        : 'Registrar serie  $setNumber/$sets',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
      body: SafeArea(
        child: restLeft > 0
            ? ColoredBox(
                color: const Color(0x99000000),
                child: _RestScreen(
                  seconds: restLeft,
                  duration: interval,
                  paused: restPaused,
                  exercise: current.title,
                  nextLabel: setNumber > 1
                      ? 'Siguiente · Serie $setNumber de $sets'
                      : 'Siguiente · Ejercicio ${exerciseIndex + 1} de ${exercises.length}',
                  onEdit: pickRest,
                  onStep: adjust,
                  onPause: togglePause,
                  onFinish: finishRest,
                ),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              minHeight: 6,
                              value: records.length / (exercises.length * sets),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text('${exerciseIndex + 1}/${exercises.length}'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      children: [
                        Text(
                          'EJERCICIO ${exerciseIndex + 1}',
                          style: TextStyle(
                            color: c.primary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                current.title,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Cambiar ejercicio en esta sesión',
                              onPressed: replaceExercise,
                              icon: const Icon(Icons.swap_horiz),
                            ),
                          ],
                        ),
                        Text(
                          '${current.group}  ·  Serie $setNumber de $sets',
                          style: TextStyle(color: c.onSurfaceVariant),
                        ),
                        if (records.isNotEmpty)
                          Card(
                            child: ListTile(
                              title: Text(
                                "Última serie · ${records.last['reps']} rep",
                              ),
                              subtitle: Text(
                                "${records.last['title']} · ${records.last['weight']} kg",
                              ),
                              trailing: const Icon(Icons.edit_outlined),
                              onTap: editWeight,
                            ),
                          ),
                        Text(
                          'Objetivo · $target',
                          style: TextStyle(
                            color: c.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                        if (current.tracker != null) ...[
                          const SizedBox(height: 14),
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(value: true, label: Text('Manual')),
                              ButtonSegment(
                                value: false,
                                label: Text('Cámara'),
                              ),
                            ],
                            selected: {manual},
                            onSelectionChanged: (v) {
                              setState(() => manual = v.first);
                              persistDraft();
                            },
                          ),
                        ],
                        if (!manual &&
                            current.tracker != null &&
                            restLeft <= 0 &&
                            !allPlannedDone &&
                            !saving &&
                            ModalRoute.isCurrentOf(context) == true)
                          SizedBox(
                            height: (MediaQuery.sizeOf(context).height * .56)
                                .clamp(340.0, 600.0),
                            child: LiveCamera(
                              current.tracker!,
                              cameraRep,
                              reps,
                              key: ValueKey(current.id),
                            ),
                          ),
                        const SizedBox(height: 18),
                        Card(
                          color: panel,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      'REPETICIONES',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        textAlign: TextAlign.end,
                                        previous == null
                                            ? 'Sin registro anterior'
                                            : "Anterior · ${previous['reps']} rep${previousWeight is num && previousWeight > 0 ? ' · $previousWeight kg' : ''}",
                                        style: TextStyle(
                                          color: c.onSurfaceVariant,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    IconButton.filledTonal(
                                      onPressed: reps > 0
                                          ? () {
                                              setState(() => reps--);
                                              repsText.text = '$reps';
                                              persistDraft();
                                            }
                                          : null,
                                      icon: const Icon(Icons.remove),
                                    ),
                                    SizedBox(
                                      width: 88,
                                      child: TextField(
                                        controller: repsText,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                          LengthLimitingTextInputFormatter(3),
                                        ],
                                        textAlign: TextAlign.center,
                                        keyboardType: TextInputType.number,
                                        style: const TextStyle(
                                          fontSize: 48,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                        decoration: const InputDecoration(
                                          border: InputBorder.none,
                                          hintText: '0',
                                        ),
                                        onChanged: (v) {
                                          setState(
                                            () => reps = int.tryParse(v) ?? 0,
                                          );
                                          persistDraft();
                                        },
                                      ),
                                    ),
                                    IconButton.filledTonal(
                                      onPressed: () => setState(() {
                                        reps++;
                                        repsText.text = '$reps';
                                        persistDraft();
                                      }),
                                      icon: const Icon(Icons.add),
                                    ),
                                  ],
                                ),
                                if (!allPlannedDone)
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: [
                                      if (previousWeight is num &&
                                          previousWeight.isFinite &&
                                          previousWeight > 0 &&
                                          previousWeight != weight)
                                        ActionChip(
                                          avatar: const Icon(
                                            Icons.history,
                                            size: 16,
                                          ),
                                          label: Text(
                                            'Usar $previousWeight kg',
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              weight = previousWeight
                                                  .toDouble();
                                              weightText.text = '$weight';
                                            });
                                            persistDraft();
                                          },
                                        ),
                                      if (int.tryParse(target) != null)
                                        ActionChip(
                                          avatar: const Icon(
                                            Icons.flag_outlined,
                                            size: 16,
                                          ),
                                          label: Text('Usar $target rep'),
                                          onPressed: () {
                                            setState(() {
                                              reps = int.parse(target);
                                              repsText.text = target;
                                            });
                                            persistDraft();
                                          },
                                        ),
                                      if (records.isNotEmpty &&
                                          records.last['id'] == current.id)
                                        ActionChip(
                                          avatar: const Icon(
                                            Icons.replay,
                                            size: 16,
                                          ),
                                          label: const Text('Copiar serie'),
                                          onPressed: () {
                                            setState(() {
                                              reps = records.last['reps'];
                                              repsText.text = '$reps';
                                              weight =
                                                  (records.last['weight']
                                                          as num)
                                                      .toDouble();
                                              weightText.text = '$weight';
                                            });
                                            persistDraft();
                                          },
                                        ),
                                    ],
                                  ),
                                const SizedBox(height: 16),
                                TextField(
                                  controller: weightText,
                                  inputFormatters: [
                                    TextInputFormatter.withFunction(
                                      (old, next) =>
                                          RegExp(r'^\d{0,4}([.,]\d{0,2})?$')
                                              .hasMatch(next.text)
                                          ? next
                                          : old,
                                    ),
                                  ],
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Peso (kg, opcional)',
                                    prefixIcon: Icon(Icons.fitness_center),
                                  ),
                                  onChanged: (v) {
                                    weight =
                                        double.tryParse(
                                          v.replaceAll(',', '.'),
                                        ) ??
                                        0;
                                    persistDraft();
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Card(
                          child: ListTile(
                            onTap: pickRest,
                            leading: const Icon(Icons.timer_outlined),
                            title: const Text('Descanso'),
                            subtitle: const Text('Ajustar o iniciar'),
                            trailing: Text(
                              _time(restDuration),
                              style: digits.copyWith(fontSize: 22),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 4, bottom: 10),
                          child: Text(
                            'Tiempo de sesión  ${_time(elapsed)}',
                            style: TextStyle(color: c.onSurfaceVariant),
                          ),
                        ),
                        if (exerciseIndex < exercises.length - 1)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              'SIGUIENTE  ·  ${exercises[exerciseIndex + 1].title}',
                              style: TextStyle(
                                color: c.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

String _time(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

class _RestScreen extends StatelessWidget {
  const _RestScreen({
    required this.seconds,
    required this.duration,
    required this.paused,
    required this.exercise,
    required this.nextLabel,
    required this.onEdit,
    required this.onStep,
    required this.onPause,
    required this.onFinish,
  });
  final int seconds, duration;
  final bool paused;
  final String exercise, nextLabel;
  final VoidCallback onEdit, onPause, onFinish;
  final ValueChanged<int> onStep;

  Widget _roundAction(
    BuildContext context, {
    required String label,
    required String tooltip,
    required VoidCallback onPressed,
    bool primary = false,
  }) => SizedBox.square(
    dimension: 78,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        padding: EdgeInsets.zero,
        backgroundColor: primary ? Colors.white : Colors.black,
        foregroundColor: primary ? Colors.black : Colors.white,
      ),
      child: Semantics(
        label: tooltip,
        excludeSemantics: true,
        child: primary
            ? Icon(
                paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                size: 36,
              )
            : Text(label),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final ringSize = (constraints.maxHeight * .38).clamp(170.0, 320.0);
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SizedBox(
                height: 50,
                child: Row(
                  children: [
                    const SizedBox(width: 48),
                    const Expanded(
                      child: Text(
                        'Descanso',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.5,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cambiar duración del descanso',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 21),
                    ),
                  ],
                ),
              ),
              SizedBox.square(
                dimension: ringSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: Size.square(ringSize),
                      painter: _RestTickRing(
                        duration == 0
                            ? 0.0
                            : (seconds / duration).clamp(0.0, 1.0),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _time(seconds),
                          style: const TextStyle(
                            fontSize: 52,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'de $duration s',
                          style: const TextStyle(
                            color: muted,
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (paused) ...[
                          const SizedBox(height: 4),
                          const Text(
                            'En pausa',
                            style: TextStyle(color: muted),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Text(
                    nextLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: muted, fontSize: 16),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    exercise,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _roundAction(
                    context,
                    label: '−15 s',
                    tooltip: 'Restar 15 segundos',
                    onPressed: () => onStep(-15),
                  ),
                  _roundAction(
                    context,
                    label: '',
                    tooltip: paused ? 'Continuar descanso' : 'Pausar descanso',
                    onPressed: onPause,
                    primary: true,
                  ),
                  _roundAction(
                    context,
                    label: '+15 s',
                    tooltip: 'Sumar 15 segundos',
                    onPressed: () => onStep(15),
                  ),
                ],
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onFinish,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  child: const Text('Terminar descanso'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RestTickRing extends CustomPainter {
  const _RestTickRing(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 72;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * .43;
    final inner = radius * .90;
    final outer = radius;
    final activeCount = (count * value).round();
    for (var i = 0; i < count; i++) {
      final angle = -math.pi / 2 + math.pi * 2 * i / count;
      final from = Offset(
        center.dx + math.cos(angle) * inner,
        center.dy + math.sin(angle) * inner,
      );
      final to = Offset(
        center.dx + math.cos(angle) * outer,
        center.dy + math.sin(angle) * outer,
      );
      final isActive = i < activeCount;
      canvas.drawLine(
        from,
        to,
        Paint()
          ..color = isActive ? Colors.white : const Color(0xff29292d)
          ..strokeWidth = size.shortestSide * .012
          ..strokeCap = StrokeCap.square,
      );
    }
  }

  @override
  bool shouldRepaint(_RestTickRing old) => old.value != value;
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.name,
    required this.records,
    required this.duration,
  });
  final String name;
  final List<Map<String, dynamic>> records;
  final int duration;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(title: const Text('Resumen')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.check_circle_rounded, color: Colors.white, size: 70),
        Text(
          name,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        Text(
          '${records.length} series · ${_time(duration)}',
          textAlign: TextAlign.center,
        ),
        Text(
          '${records.map((r) => r["id"]).toSet().length} ejercicios · ${records.fold<int>(0, (sum, r) => sum + (r["reps"] as int))} repeticiones',
          textAlign: TextAlign.center,
        ),
        if (records.any((r) => r["weight"] > 0))
          Text(
            'Volumen registrado · ${records.fold<double>(0, (sum, r) => sum + (r["weight"] as num) * (r["reps"] as int)).toStringAsFixed(1)} kg',
            textAlign: TextAlign.center,
          ),
        const SizedBox(height: 20),
        for (final r in records)
          Card(
            color: panel,
            elevation: 0,
            child: ListTile(
              title: Text('${r['title']} · serie ${r['set']}'),
              subtitle: Text(
                '${r['reps']} repeticiones${(r['weight'] as num) > 0 ? ' · ${r['weight']} kg' : ''}',
              ),
            ),
          ),
        FilledButton(
          onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
          child: const Text('Volver al inicio'),
        ),
      ],
    ),
  );
}
