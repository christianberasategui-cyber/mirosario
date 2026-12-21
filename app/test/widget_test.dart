import 'package:flutter/material.dart';
import 'dart:ui' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rosario_criollo/main.dart';

void main() {
  testWidgets('la pantalla principal carga y el modo sin audio avanza',
      (tester) async {
    SharedPreferences.setMockInitialValues({'modo': 2}); // sin audio
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    await tester.pumpWidget(const RosarioApp());
    await tester
        .runAsync(() => Future.delayed(const Duration(milliseconds: 800)));
    await tester.pump();
    await tester
        .runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.widgetWithText(FilledButton, 'Recemos juntos'), findsOneWidget);
    expect(find.textContaining('misterio'), findsWidgets);
    await tester.tap(find.widgetWithText(FilledButton, 'Recemos juntos'));
    await tester.pump();
    expect(
        find.textContaining('Por la señal de la santa cruz'), findsOneWidget);
    await tester.tap(find.text('Siguiente'));
    await tester.pump();
    expect(find.textContaining('En el nombre del Padre'), findsOneWidget);
  });
}
