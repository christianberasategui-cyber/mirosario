import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mi_rosario/main.dart';

void main() {
  testWidgets('tocar la pintura abre su ficha', (tester) async {
    SharedPreferences.setMockInitialValues({'modo': 2});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    await tester.pumpWidget(const RosarioApp());
    await tester
        .runAsync(() => Future.delayed(const Duration(milliseconds: 800)));
    await tester.pump();
    await tester
        .runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.bySemanticsLabel('Ver la ficha de la pintura'));
    await tester.pumpAndSettle();
    expect(find.text('Cerrar'), findsOneWidget);
    expect(find.textContaining('Imagen generada con IA'), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('Cerrar'), findsNothing);
  });
}
