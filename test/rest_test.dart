import 'package:forma/catalog/entry.dart';
import 'package:forma/training/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/history/stats.dart';
import 'package:forma/history/store.dart';
import 'package:forma/training/rest_picker.dart';
import 'package:forma/ui/design.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:forma/training/dial.dart';

// The ambient waves and button lights loop continuously.
Future<void> advance(WidgetTester t) async {
  await t.pump();
  for (int i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('La sesión conserva su hora de inicio al pausar y reanudar', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = Store(await SharedPreferences.getInstance());
    final entry = Entry({
      'id': 'lifecycle-row',
      'name': 'Remo',
      'group': 'Espalda',
      'images': <String>[],
      'gym': true,
      'cal': false,
    });
    await t.pumpWidget(
      MaterialApp(theme: formaTheme(), home: Session(entry, store)),
    );
    await advance(t);
    final startedAt = DateTime.tryParse(
      store.draft?['sessionStartedAt'] as String? ?? '',
    );
    expect(startedAt, isNotNull);

    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await advance(t);
    expect(store.draft?['sessionStartedAt'], startedAt!.toIso8601String());
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await advance(t);
    expect(store.draft?['sessionStartedAt'], startedAt.toIso8601String());
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Recuperar peso de la serie correspondiente no modifica repeticiones',
    (t) async {
      SharedPreferences.setMockInitialValues({});
      final store = Store(await SharedPreferences.getInstance());
      await store.saveWorkout(
        name: 'Ayer',
        duration: 90,
        exercises: [
          for (int i in [1, 2])
            {
              'id': 'row',
              'title': 'Remo',
              'set': i,
              'weight': i * 15,
              'reps': 8,
            },
        ],
      );
      final entry = Entry({
        'id': 'row',
        'name': 'Remo',
        'group': 'Espalda',
        'images': <String>[],
        'gym': true,
        'cal': false,
      });
      await t.pumpWidget(
        MaterialApp(theme: formaTheme(), home: Session(entry, store)),
      );
      await advance(t);
      final chip = find.text('Usar 15 kg');
      await t.ensureVisible(chip);
      await advance(t);
      await t.tap(chip);
      await advance(t);
      expect(store.draft!['weight'], 15);
      expect(store.draft!['reps'], 0);
      await t.pumpWidget(const SizedBox());
    },
  );

  test('Volumen y marcas personales incluyen el historial anterior', () {
    final stats = TrainingStats([
      {'title': 'Remo', 'reps': 10, 'weight': 10},
      {
        'exercises': [
          {'title': 'Remo', 'reps': 5, 'weight': 12.5},
          {'title': 'Flexión', 'reps': 7},
        ],
      },
    ]);
    expect(stats.volume, 162.5);
    expect(stats.series, 3);
    expect(stats.best, {'Remo': 12.5});
  });
  test('Los descansos guardados se mantienen dentro de diez minutos', () async {
    SharedPreferences.setMockInitialValues({
      'rest.default': 900,
      'rest.recent': ['900', '45', 'bad'],
    });
    final store = Store(await SharedPreferences.getInstance());
    expect(store.defaultRest, 600);
    expect(store.recentRests, [600, 45]);
    await store.rememberRest(900, makeDefault: true);
    expect(store.defaultRest, 600);
    expect(store.recentRests.first, 600);
  });
  testWidgets('La esfera de descanso no permite pasar de diez minutos', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: formaTheme(),
        home: const Scaffold(body: Dial(600, null, max: maxRestSeconds)),
      ),
    );
    expect(find.text('10:00'), findsWidgets);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('El dial de rutina respeta 3 h y avanza por minutos', (t) async {
    var seconds = 107 * 60 + 59;
    await t.pumpWidget(
      MaterialApp(
        theme: formaTheme(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, refresh) => Dial(
              seconds,
              (next) => refresh(() => seconds = next),
              max: 3 * 60 * 60,
              stepSeconds: 60,
            ),
          ),
        ),
      ),
    );
    await t.tap(find.byTooltip('Sumar un minuto'));
    await t.pump(const Duration(milliseconds: 200));
    expect(seconds, 108 * 60 + 59);
    expect(find.text('1:48:59'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('El dial de rutina limita el ajuste a 3 h', (t) async {
    var seconds = 3 * 60 * 60 - 1;
    await t.pumpWidget(
      MaterialApp(
        theme: formaTheme(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, refresh) => Dial(
              seconds,
              (next) => refresh(() => seconds = next),
              max: 3 * 60 * 60,
              stepSeconds: 60,
            ),
          ),
        ),
      ),
    );
    await t.tap(find.byTooltip('Sumar un minuto'));
    await t.pump(const Duration(milliseconds: 200));
    expect(seconds, 3 * 60 * 60);
    expect(find.text('3:00:00'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('Iniciar, pausar, continuar y saltar el descanso', (t) async {
    SharedPreferences.setMockInitialValues({});
    final store = Store(await SharedPreferences.getInstance());
    final e = Entry({
      'id': 'other',
      'name': 'Remo',
      'group': 'Espalda',
      'images': <String>[],
      'gym': true,
      'cal': false,
    });
    await t.pumpWidget(
      MaterialApp(theme: formaTheme(), home: Session(e, store)),
    );
    await advance(t);
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await advance(t);
      await t.tap(f);
      await advance(t);
    }

    await tap(find.text('Descanso'));
    await tap(find.text('0:30'));
    await tap(find.byTooltip('Iniciar descanso'));
    expect(store.draft!['restDuration'], 30);
    await tap(find.byIcon(Icons.pause_rounded));
    expect(store.draft!['restPaused'], true);
    await tap(find.byIcon(Icons.play_arrow_rounded));
    expect(store.draft!['restPaused'], false);
    await tap(find.text('Terminar descanso'));
    expect(store.draft!['restLeft'], 0);
    await t.pumpWidget(const SizedBox());
  });
  for (final width in [320.0, 430.0]) {
    testWidgets('Descanso en pantalla de $width', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(width, 680);
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      final store = Store(await SharedPreferences.getInstance());
      RestChoice? result;
      await t.pumpWidget(
        MaterialApp(
          theme: formaTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => FilledButton(
                onPressed: () async {
                  result = await pickDuration(
                    context,
                    store,
                    store.defaultRest,
                    defaults: true,
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f);
        await advance(t);
        await t.tap(f);
        await advance(t);
      }

      await tap(find.text('Abrir'));
      expect(find.byType(Dial), findsOneWidget);
      await tap(find.text('2:00'));
      await tap(find.byTooltip('Aplicar'));
      expect(result?.seconds, 120);
      expect(store.defaultRest, 120);
      await tap(find.text('Abrir'));
      expect(find.text('Recientes'), findsOneWidget);
      await tap(find.byTooltip('Sumar 15 segundos'));
      await advance(t);
      expect(find.text('2:15'), findsWidgets);
      await advance(t);
      await tap(find.byTooltip('Cancelar'));
      expect(find.byType(Dial), findsNothing);
      expect(store.defaultRest, 120);
      expect(store.recentRests, [120]);
      expect(t.takeException(), isNull);
    });
  }
}
