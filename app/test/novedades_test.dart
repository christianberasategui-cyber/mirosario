import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mi_rosario/main.dart';

void main() {
  final d = Datos(jsonDecode(File('assets/data.json').readAsStringSync()));

  test('cada misterio tiene su fruto', () {
    for (final s in Datos.series) {
      for (var m = 1; m <= 5; m++) {
        expect(d.fruto(s, m), isNotEmpty, reason: '$s-$m');
      }
    }
    expect(d.fruto('goz', 1), 'la humildad');
  });

  test('desde 2027 las lecturas son de Straubinger', () {
    final antes = d.lectura('goz', 1, hoy: DateTime(2026, 12, 31, 23, 59))!;
    final despues = d.lectura('goz', 1, hoy: DateTime(2027, 1, 1))!;
    expect(despues[1], startsWith('Y entrado donde ella estaba'));
    expect(antes[1], isNot(despues[1]));
    for (final s in Datos.series) {
      for (var m = 1; m <= 5; m++) {
        expect(d.lectS['$s-$m'], isNotNull, reason: '$s-$m');
      }
    }
  });

  test('las dos partes del Avemaría turnan tres grabaciones', () {
    final claves = <String>{};
    for (final t in turnoAvemaria) {
      for (var c = 1; c <= 3; c++) {
        final p = Paso('', 'Vos', Lado.grupo, 1, c);
        final k = clavesDeAudio(Paso(
                d.ave.firstWhere((a) => 't-${fnv(a.trim())}' == t),
                p.quien,
                p.lado,
                p.misterio,
                p.cuenta))
            .single;
        claves.add(k);
      }
    }
    expect(claves.length, 6);
    expect(claves, containsAll(['t-81fcd41b-3', 't-bac23939-2']));
  });

  testWidgets('el fruto se anuncia después del misterio',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        {'modo': 2, 'inicioYSalve': false, 'conReflexion': false});
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2.0;
    await tester.pumpWidget(const RosarioApp());
    await tester
        .runAsync(() => Future.delayed(const Duration(milliseconds: 800)));
    await tester.pump();
    await tester
        .runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Listo para comenzar'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Recemos juntos'));
    await tester.pump();
    expect(find.text('Anuncio'), findsOneWidget);
    await tester.tap(find.text('Siguiente'));
    await tester.pump();
    expect(find.text('Fruto'), findsOneWidget);
    expect(find.textContaining('Fruto del misterio: '), findsOneWidget);
    for (var i = 0; i < 400 && find.text('Terminar').evaluate().isEmpty; i++) {
      await tester.tap(find.text('Siguiente'));
      await tester.pump();
    }
    await tester.tap(find.text('Terminar'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Fin del rosario'), findsOneWidget);
    expect(find.text('Mis días de rezo'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
