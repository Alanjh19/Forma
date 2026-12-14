import 'package:flutter_test/flutter_test.dart';
import 'package:forma/main.dart';
import 'package:forma/catalog/exercise.dart';
import 'package:forma/training/counter.dart';
import 'package:forma/history/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
    SharedPreferences.setMockInitialValues({});
    final store = Store(await SharedPreferences.getInstance());
    await t.pumpWidget(Forma(store));
    for (final text in [
      'Elegir ejercicio',
      'Sentadilla',
      'Empezar serie',
      'Repetición',
      'Finalizar y guardar',
      'Volver al inicio',
      'Historial',
    ]) {
      await t.tap(find.text(text));
      if (text == "Elegir ejercicio") {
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
      await t.pumpAndSettle();
    }
    expect(find.textContaining('Sentadilla · 1 rep.'), findsOneWidget);
  });
}
