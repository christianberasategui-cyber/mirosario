import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mi_rosario/main.dart';

void main() {
  testWidgets('Ajustes muestra el santoral y los rosarios rezados',
      (tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('flutter_tts'), (call) async => 1);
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
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.dragUntilVisible(
        find.text('SANTORAL'), find.byType(ListView).last, const Offset(0, -300));
    expect(find.text('ORACIÓN A MARÍA ROSA MÍSTICA'), findsOneWidget);
    // el próximo santo puede quedar justo debajo del borde
    await tester.dragUntilVisible(find.textContaining('Mañana, '),
        find.byType(ListView).last, const Offset(0, -80));
    expect(find.textContaining('Mañana, '), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
