import 'package:flutter/material.dart' show Icons, Size, SizedBox;

import 'dart:convert';
import 'dart:io';

import 'package:forma/catalog/entry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/main.dart';
import 'package:forma/catalog/exercise.dart';
import 'package:forma/training/counter.dart';
import 'package:forma/history/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The ambient waves and button lights loop continuously.
Future<void> advance(WidgetTester t) async {
  await t.pump();
  for (int i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('Catálogo local y correspondencia con la cámara', () {
    final data = jsonDecode(
      File('assets/exercises/index.json').readAsStringSync(),
    ) as List;
    final entries = data.map((row) => Entry(row)).toList();
    expect(entries.map((e) => e.id).toSet(), hasLength(415));
    expect(entries.expand((e) => e.images), hasLength(796));
    expect(
      entries.map((e) => e.tracker).whereType<Exercise>(),
      unorderedEquals(Exercise.values),
    );
  });
  for (final exercise in Exercise.values) {
    test(exercise.name, () {
      final c = Counter(exercise);
      void hold(double? a) {
        for (var i = 0; i < 6; i++) {
          c.sample(a);
        }
      }

      hold(170);
      hold(50);
      hold(null);
      hold(170);
      expect(c.reps, 0);
      c.sample(50);
      hold(170);
      expect(c.reps, 0);
      hold(50);
      hold(170);
      expect(c.reps, 1);
    });
  }
  testWidgets('Serie manual e historial', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(393, 852);
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = Store(await SharedPreferences.getInstance());
    await t.pumpWidget(Forma(store));
    for (final text in [
      'Explorar ejercicios uno por uno',
      'Sentadilla',
      'Empezar serie',
      'Añadir repetición',
      'Registrar serie  1/1',
      'Guardar entrenamiento',
      'Volver al inicio',
      'Historial',
    ]) {
      if (text == 'Empezar serie') {
        await t.tap(find.byTooltip('Pausar'));
        await t.pump();
        await t.tap(find.byTooltip('Siguiente'));
        await t.pump();
        expect(find.text('Final · 2/2'), findsOneWidget);
      }
      if (text == 'Añadir repetición') {
        await t.ensureVisible(find.byIcon(Icons.add));
        await t.tap(find.byIcon(Icons.add));
      } else {
        expect(find.text(text), findsOneWidget, reason: text);
        await t.ensureVisible(find.text(text));
        await t.pump();
        await t.tap(find.text(text));
      }
      if (text == "Explorar ejercicios uno por uno") {
        await t.pump();
        for (
          var i = 0;
          i < 100 && find.text("Sentadilla").evaluate().isEmpty;
          i++
        ) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await t.pump(const Duration(milliseconds: 50));
        }
      }
      await advance(t);
    }
    await advance(t);
    expect(store.sessions.single['exercises'].single['reps'], 1);
    expect(find.textContaining('1 series · 1 rep.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
