import 'package:forma/catalog/library.dart';
import 'package:forma/history/store.dart';
import 'package:forma/ui/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pumpLibrary(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('El catálogo aplica búsqueda y filtros sin perder el total', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = Store(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      MaterialApp(theme: formaTheme(), home: Library(store)),
    );
    for (var i = 0; i < 30 && find.text('415').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await pumpLibrary(tester);
    }
    expect(find.text('415'), findsOneWidget);

    await tester.tap(find.byTooltip('Ejercicios compatibles con cámara'));
    await pumpLibrary(tester);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Sentadilla'), findsOneWidget);

    await tester.tap(find.byTooltip('Mostrar todos los ejercicios'));
    await pumpLibrary(tester);
    final search = find.byType(TextField);
    await tester.enterText(search, 'flexion');
    await pumpLibrary(tester);
    expect(find.text('17'), findsOneWidget);
    expect(find.text('Flexión'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
