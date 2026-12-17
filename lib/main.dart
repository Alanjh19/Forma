import 'ui/controls.dart';
import 'catalog/routine_picker.dart';

import 'package:flutter/cupertino.dart' show CupertinoIcons;

import 'ui/today.dart';
import 'ui/design.dart';
import 'ui/silk.dart';
import 'ui/tools.dart';
import 'training/rest_picker.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog/library.dart';
import 'catalog/entry.dart';
import 'history/store.dart';
import 'history/history.dart';
import 'profile/profile.dart';
import 'training/session.dart';
import 'training/plan_review.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(Forma(Store(await SharedPreferences.getInstance())));
}

class Forma extends StatelessWidget {
  const Forma(this.store, {super.key});
  final Store store;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Forma',
    debugShowCheckedModeBanner: false,
    theme: formaTheme(),
    scrollBehavior: const MaterialScrollBehavior().copyWith(overscroll: false),
    builder: (context, child) => child ?? const SizedBox.shrink(),
    home: Home(store),
  );
}

class Home extends StatefulWidget {
  const Home(this.store, {super.key});
  final Store store;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  bool routeOpen = false;
  Future<void> open(Widget page) async {
    if (page is Session &&
        (page.exercise != null || page.exercises != null) &&
        widget.store.draft != null) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          actionsOverflowButtonSpacing: 12,
          title: const Text('Hay una sesión pendiente'),
          content: const Text(
            'Empezar otra reemplazará el avance sin guardar.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Reemplazar'),
            ),
          ],
        ),
      );
      if (!mounted || replace != true) return;
    }
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() => routeOpen = true);
    try {
      await Navigator.push(
        context,
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => page,
          transitionDuration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 260),
          reverseTransitionDuration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 200),
          transitionsBuilder: (_, animation, _, child) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0.035, 0),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: child,
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => routeOpen = false);
    }
  }

  Future<void> _prepareWorkout(
    Store store, {
    List<String> initial = const [],
    PlanSettings? previous,
  }) async {
    final entries = await Entry.load();
    if (!mounted) return;
    final selectedIds = await showModalBottomSheet<List<String>>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => RoutinePicker(
        entries,
        store.favorites,
        initialSelection: initial,
        title: 'Elige ejercicios',
      ),
    );
    if (!mounted || selectedIds == null || selectedIds.isEmpty) return;
    var ids = selectedIds;
    final byId = {for (final entry in entries) entry.id: entry};
    var settings =
        previous ??
        (sets: 3, reps: '10', rest: store.defaultRest, changeExercises: false);
    while (mounted) {
      final chosen = ids.map((id) => byId[id]).whereType<Entry>().toList();
      if (chosen.isEmpty) return;
      if (!mounted) return;
      final plan = await reviewPlan(context, chosen, store, settings);
      if (!mounted || plan == null) return;
      if (plan.changeExercises) {
        final revisedIds = await showModalBottomSheet<List<String>>(
          context: context,
          useSafeArea: true,
          isScrollControlled: true,
          builder: (_) => RoutinePicker(
            entries,
            store.favorites,
            title: 'Edita los ejercicios',
            initialSelection: ids,
          ),
        );
        if (!mounted || revisedIds == null || revisedIds.isEmpty) return;
        ids = revisedIds;
        settings = plan;
        continue;
      }
      await open(
        Session.routine(
          chosen,
          store,
          name: 'Entrenamiento de hoy',
          plannedSets: plan.sets,
          restSeconds: plan.rest,
          targetReps: plan.reps,
        ),
      );
      return;
    }
  }

  Future<void> _repeatWorkout(Map<String, dynamic> session) async {
    final entries = await Entry.load();
    if (!mounted) return;
    final byId = {for (final entry in entries) entry.id: entry};
    final rows = session['exercises'] as List? ?? const [];
    final ids = <String>[];
    for (final row in rows) {
      if (row is Map && row['id'] is String && !ids.contains(row['id'])) {
        ids.add(row['id'] as String);
      }
    }
    if (ids.isEmpty && session['id'] is String) {
      ids.add(session['id'] as String);
    }
    final chosen = ids.map((id) => byId[id]).whereType<Entry>().toList();
    if (chosen.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se encontraron esos ejercicios en el catálogo actual.',
          ),
        ),
      );
      return;
    }
    final settings = await reviewPlan(context, chosen, widget.store, (
      sets: 3,
      reps: '10',
      rest: widget.store.defaultRest,
      changeExercises: false,
    ));
    if (!mounted || settings == null) return;
    if (settings.changeExercises) {
      await _prepareWorkout(widget.store, initial: ids, previous: settings);
      return;
    }
    final previousName = session['name'] as String? ?? 'Entrenamiento';
    await open(
      Session.routine(
        chosen,
        widget.store,
        name: 'Repetir · $previousName',
        plannedSets: settings.sets,
        restSeconds: settings.rest,
        targetReps: settings.reps,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final screen = Scaffold(
      appBar: AppBar(
        title: Text(const ['Forma', 'Rutinas', 'Reloj', 'Calendario'][tab]),
        actions: [
          IconButton(
            tooltip: 'Mi perfil',
            onPressed: () => open(Profile(store)),
            icon: const Icon(CupertinoIcons.person_crop_circle),
          ),
        ],
      ),
      bottomNavigationBar: Dock(tab, (v) => setState(() => tab = v)),
      body: SafeArea(
        child: IndexedStack(
          index: tab,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 42),
                  children: [
                    Text(
                      store.name.isEmpty
                          ? 'Entrena hoy'
                          : 'Hola, ${store.name}',
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1.2,
                          ),
                    ),
                    const SizedBox(height: 24),
                    Today(
                      store,
                      () => open(History(store, onRepeat: _repeatWorkout)),
                    ),
                    const SizedBox(height: 16),
                    if (store.draft != null)
                      FilledButton.icon(
                        onPressed: () => open(Session.resume(store)),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          'Continuar · ${store.draft!['name'] ?? 'Entrenamiento'}',
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(58),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    if (store.draft != null) const SizedBox(height: 8),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: store.draft == null
                            ? Colors.white
                            : frost,
                        foregroundColor: store.draft == null
                            ? Colors.black
                            : Colors.white,
                        minimumSize: const Size.fromHeight(58),
                      ),
                      onPressed: () => _prepareWorkout(store),
                      icon: const Icon(Icons.playlist_add_check_rounded),
                      label: const Text('Preparar entrenamiento'),
                    ),
                    const SizedBox(height: 4),
                    TextButton.icon(
                      onPressed: () => open(Library(store)),
                      icon: const Icon(Icons.search_rounded, size: 18),
                      label: const Text('Explorar ejercicios uno por uno'),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: () => setState(() => tab = 1),
                      icon: const Icon(Icons.list_alt),
                      label: const Text('Mis rutinas'),
                    ),
                  ],
                ),
              ),
            ),
            ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'Elige una rutina para revisar las series antes de empezar.',
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Mis rutinas',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (store.routines.isNotEmpty)
                      IconButton(
                        onPressed: () => _createRoutine(context, store),
                        icon: const Icon(Icons.add_circle_outline),
                        tooltip: 'Crear rutina',
                      ),
                  ],
                ),
                if (store.routines.isEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _createRoutine(context, store),
                    icon: const Icon(Icons.add),
                    label: const Text('Crear primera rutina'),
                  ),
                for (final r in store.routines)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.playlist_play),
                      title: Text(r['name'] as String),
                      subtitle: Text(
                        '${(r['ids'] as List).length} ejercicios guardados',
                      ),
                      onTap: () => _playRoutine(context, store, r),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Editar rutina',
                        onPressed: () => _editRoutine(context, store, r),
                      ),
                    ),
                  ),
              ],
            ),
            ClockPage(store),
            CalendarPage(
              store,
              () => open(History(store, onRepeat: _repeatWorkout)),
            ),
          ],
        ),
      ),
    );
    return tab == 0 && !routeOpen ? Silk(screen) : screen;
  }

  Future<void> _editRoutine(
    BuildContext context,
    Store store,
    Map<String, dynamic> routine,
  ) async {
    final sets = TextEditingController(text: '${routine['sets'] ?? 3}'),
        reps = TextEditingController(text: '${routine['reps'] ?? '10'}'),
        rest = TextEditingController(text: '${routine['rest'] ?? 90}');
    final value = await showDialog<List<String>>(
      context: context,
      builder: (ctx) => AlertDialog(
        actionsOverflowButtonSpacing: 12,
        scrollable: true,
        title: Text('Editar ${routine['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [Targets(sets, reps), RestField(rest, store)],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, ['reorder']),
            icon: const Icon(Icons.drag_handle),
            label: const Text('Orden'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ['delete']),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, [sets.text, reps.text, rest.text]),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    sets.dispose();
    reps.dispose();
    rest.dispose();
    if (value == null) return;
    if (value.first == 'reorder') {
      final ids = (routine['ids'] as List).cast<String>();
      final entries = await Entry.load();
      if (!context.mounted) return;
      final byId = {for (final e in entries) e.id: e};
      final ordered = ids.map((id) => byId[id]).whereType<Entry>().toList();
      final result = await showModalBottomSheet<List<String>>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, refresh) => SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(ctx).height * .7,
              child: Column(
                children: [
                  Expanded(
                    child: ReorderableListView(
                      padding: const EdgeInsets.all(16),
                      header: Text(
                        'Mantén y arrastra para cambiar el orden',
                        style: Theme.of(ctx).textTheme.titleMedium,
                      ),
                      children: [
                        for (final e in ordered)
                          ListTile(
                            key: ValueKey(e.id),
                            leading: const Icon(Icons.drag_indicator),
                            title: Text(e.title),
                            subtitle: Text(e.group),
                          ),
                      ],
                      onReorderItem: (oldIndex, newIndex) {
                        refresh(() {
                          final item = ordered.removeAt(oldIndex);
                          ordered.insert(newIndex, item);
                        });
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: FilledButton(
                      onPressed: () =>
                          Navigator.pop(ctx, ordered.map((e) => e.id).toList()),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: const Text('Guardar orden'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (result != null) {
        await store.updateRoutine({...routine, 'ids': result});
        if (mounted) setState(() {});
      }
      return;
    } else if (value.first == 'delete') {
      await store.deleteRoutine(routine['name'] as String);
    } else {
      await store.updateRoutine({
        ...routine,
        'sets': (int.tryParse(value[0]) ?? 3).clamp(1, 10),
        'reps': value[1],
        'rest': (int.tryParse(value[2]) ?? 90).clamp(0, 600),
      });
    }
    if (mounted) setState(() {});
  }

  Future<void> _createRoutine(BuildContext context, Store store) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        actionsOverflowButtonSpacing: 12,
        scrollable: true,
        title: const Text('1 de 3 · Nombra tu rutina'),
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Después elegirás ejercicios y definirás series y descanso.',
            ),
            const SizedBox(height: 16),
            Form(
              key: formKey,
              child: TextFormField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nombre de la rutina',
                  hintText: 'Ej. Pierna y glúteo',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Escribe un nombre para continuar'
                    : store.routines.any(
                        (r) =>
                            r['name'].toString().toLowerCase() ==
                            value.trim().toLowerCase(),
                      )
                    ? 'Ya existe una rutina con este nombre'
                    : null,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(ctx, controller.text.trim());
              }
            },
            child: const Text('Elegir ejercicios'),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (name == null || name.isEmpty || !context.mounted) return;
    final entries = await Entry.load();
    if (!context.mounted) return;
    final accepted = await showModalBottomSheet<List<String>>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => RoutinePicker(entries, store.favorites),
    );
    if (accepted != null && accepted.isNotEmpty) {
      if (!context.mounted) return;
      final sets = TextEditingController(text: '3'),
          reps = TextEditingController(text: '10'),
          rest = TextEditingController(text: store.defaultRest.toString());
      final config = await showDialog<List<String>>(
        context: context,
        builder: (ctx) => AlertDialog(
          actionsOverflowButtonSpacing: 12,
          scrollable: true,
          title: const Text('3 de 3 · Series y descanso'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [Targets(sets, reps), RestField(rest, store)],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(ctx, [sets.text, reps.text, rest.text]),
              child: const Text('Guardar rutina'),
            ),
          ],
        ),
      );
      if (!mounted) {
        sets.dispose();
        reps.dispose();
        rest.dispose();
        return;
      }
      sets.dispose();
      reps.dispose();
      rest.dispose();
      if (config == null) return;
      await store.updateRoutine({
        'name': name,
        'ids': accepted,
        'sets': (int.tryParse(config[0]) ?? 3).clamp(1, 10),
        'reps': config[1],
        'rest': (int.tryParse(config[2]) ?? 90).clamp(0, 600),
      });
      if (mounted) setState(() {});
    }
  }

  Future<void> _playRoutine(
    BuildContext context,
    Store store,
    Map<String, dynamic> routine,
  ) async {
    final entries = await Entry.load();
    if (!context.mounted) return;
    final ids = (routine['ids'] as List).cast<String>();
    final byId = {for (final entry in entries) entry.id: entry};
    final exercises = ids.map((id) => byId[id]).whereType<Entry>().toList();
    if (exercises.isEmpty) return;
    var plan = (
      sets: routine['sets'] as int? ?? 3,
      reps: routine['reps']?.toString() ?? '10',
      rest: routine['rest'] as int? ?? store.defaultRest,
      changeExercises: false,
    );
    while (true) {
      if (!context.mounted) return;
      final result = await reviewPlan(context, exercises, store, plan);
      if (result == null || !context.mounted) return;
      plan = result;
      if (!plan.changeExercises) {
        await open(
          Session.routine(
            exercises,
            store,
            name: routine['name'],
            plannedSets: plan.sets,
            restSeconds: plan.rest,
            targetReps: plan.reps,
          ),
        );
        return;
      }
      final selection = await showModalBottomSheet<List<String>>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => RoutinePicker(
          entries,
          store.favorites,
          initialSelection: exercises.map((e) => e.id).toList(),
        ),
      );
      if (selection != null && selection.isNotEmpty) {
        exercises
          ..clear()
          ..addAll(selection.map((id) => byId[id]!).toList());
      }
    }
  }
}
