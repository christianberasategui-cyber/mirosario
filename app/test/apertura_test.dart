import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mi_rosario/main.dart';

Future<List<String>> _comienzo(WidgetTester tester, bool tradicional,
    {bool todo = false}) async {
  rootBundle.clear();
  SharedPreferences.setMockInitialValues(
      {
    'modo': 2,
    'aperturaTradicional': tradicional,
    'credo': todo,
    'virtudes': todo,
  });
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
    'Creo en Dios, Padre': 'CREDO',
    'Para que Dios nos aumente': 'INT',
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
  testWidgets('con Credo e intenciones', (tester) async {
    expect(await _comienzo(tester, true, todo: true),
        ['CREDO', 'PN', 'INT', 'AVE', 'INT', 'AVE', 'INT', 'AVE', 'GL']);
  });
  test('están las grabaciones del Credo y las intenciones', () {
    for (final t in [...credoTexto, ...virtudesTexto]) {
      for (final g in ['m', 'h']) {
        expect(File('assets/voz/$g/t-${fnv(t)}.mp3').existsSync(), isTrue);
      }
    }
  });
}
