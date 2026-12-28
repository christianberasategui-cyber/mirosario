import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mi_rosario/main.dart';

void main() {
  test('cada autor tiene los veinte misterios, su descripción y sus audios',
      () {
    final d = Datos(jsonDecode(File('assets/data.json').readAsStringSync()));
    expect(d.autores.first, 'jp2');
    for (final a in d.autores) {
      expect(d.bio[a], isNotEmpty);
      for (final s in Datos.series) {
        for (var m = 1; m <= 5; m++) {
          final r = d.reflexion(s, m, a)!;
          expect(r.autor.startsWith('Inspirada en '), d.inspirados.contains(a));
          for (var i = 0; i < r.texto.split('\n\n').length; i++) {
            expect(File('assets/voz/m/$s-$m-$a-$i.mp3').existsSync(), isTrue,
                reason: '$s-$m-$a-$i');
          }
        }
      }
    }
  });

  testWidgets('la descripción se ve en la reflexión de san Juan Pablo II',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        {'modo': 2, 'inicioYSalve': false, 'autor2': 'jp2'});
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2.0;
    await tester.pumpWidget(const RosarioApp());
    await tester
        .runAsync(() => Future.delayed(const Duration(milliseconds: 800)));
    await tester.pump();
    await tester
        .runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.widgetWithText(FilledButton, 'Recemos juntos'));
    await tester.pump();
    // anuncio, fruto del misterio y lectura
    for (var i = 0; i < 3; i++) {
      expect(find.textContaining('Papa entre 1978 y 2005'), findsNothing);
      await tester.tap(find.text('Siguiente'));
      await tester.pump();
    }
    expect(find.text('Reflexión · Inspirada en san Juan Pablo II'),
        findsOneWidget);
    expect(find.textContaining('Papa entre 1978 y 2005'), findsOneWidget);
    await tester.tap(find.text('Siguiente'));
    await tester.pump();
    expect(find.textContaining('Papa entre 1978 y 2005'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
