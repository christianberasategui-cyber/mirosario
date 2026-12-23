import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mi_rosario/main.dart';

Future<List<String>> _comienzo(WidgetTester tester, bool tradicional) async {
  rootBundle.clear();
  SharedPreferences.setMockInitialValues(
      {'modo': 2, 'aperturaTradicional': tradicional});
  tester.view.physicalSize = const Size(720, 1280);
  tester.view.devicePixelRatio = 2.0;
  await tester.pumpWidget(RosarioApp(key: UniqueKey()));
  await tester
      .runAsync(() => Future.delayed(const Duration(milliseconds: 800)));
  await tester.pump();
  await tester
      .runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(find.widgetWithText(FilledButton, 'Recemos juntos'));
  await tester.pump();
  const claves = {
    'Padre nuestro, que': 'PN',
    'Dios te salve, María': 'AVE',
    'Gloria al Padre': 'GL',
  };
  final o = <String>[];
  for (var i = 0; i < 30 && find.text('Anuncio').evaluate().isEmpty; i++) {
    claves.forEach((t, k) {
      if (find.textContaining(t).evaluate().isNotEmpty) o.add(k);
    });
    await tester.tap(find.text('Siguiente'));
    await tester.pump();
  }
  expect(find.text('Anuncio'), findsOneWidget);
  return o;
}

void main() {
  testWidgets('comienzo breve: va directo al misterio', (tester) async {
    expect(await _comienzo(tester, false), isEmpty);
  });
  testWidgets('comienzo tradicional: Padrenuestro, tres Avemarías y Gloria',
      (tester) async {
    expect(await _comienzo(tester, true), ['PN', 'AVE', 'AVE', 'AVE', 'GL']);
  });
}
