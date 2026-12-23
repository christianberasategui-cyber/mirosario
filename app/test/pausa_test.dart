// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mi_rosario/main.dart';

/// Reproductor simulado: cada audio dura cuatro segundos.
class _Falso extends AudioplayersPlatformInterface {
  final ev = StreamController<AudioEvent>.broadcast();
  final sonados = <String>[];
  var resto = 0, sonando = false;
  @override
  Stream<AudioEvent> getEventStream(String playerId) => ev.stream;
  @override
  Future<void> setSourceUrl(String playerId, String url,
      {bool? isLocal, String? mimeType}) async {
    sonados.add(url.split('/').last);
    resto = 40;
    Timer.run(() => ev.add(const AudioEvent(
        eventType: AudioEventType.prepared, isPrepared: true)));
  }

  @override
  Future<void> resume(String playerId) async {
    sonando = true;
    Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!sonando) return t.cancel();
      if (--resto > 0) return;
      t.cancel();
      sonando = false;
      ev.add(const AudioEvent(eventType: AudioEventType.complete));
    });
  }

  @override
  Future<void> pause(String playerId) async => sonando = false;
  @override
  Future<void> stop(String playerId) async => sonando = false;
  @override
  Future<int?> getDuration(String playerId) async => 4000;
  @override
  Future<int?> getCurrentPosition(String playerId) async => 0;
  @override
  dynamic noSuchMethod(Invocation i) => Future<void>.value();
}

class _Global extends GlobalAudioplayersPlatformInterface {
  @override
  Stream<GlobalAudioEvent> getGlobalEventStream() => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation i) => Future<void>.value();
}

class _Cache extends AudioCache {
  @override
  Future<String> loadPath(String fileName) async => fileName;
}

void main() {
  testWidgets('la pausa congela el rezo y continuar sigue desde ahí',
      (tester) async {
    final a = _Falso();
    AudioplayersPlatformInterface.instance = a;
    GlobalAudioplayersPlatformInterface.instance = _Global();
    AudioCache.instance = _Cache();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('flutter_tts'), (c) async => 1);
    SharedPreferences.setMockInitialValues({'modo': 1});
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2.0;
    await tester.pumpWidget(const RosarioApp());
    await tester
        .runAsync(() => Future.delayed(const Duration(milliseconds: 800)));
    await tester.pump();
    await tester
        .runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 500));
    Future<void> pasar(double seg) async {
      for (var i = 0; i < seg * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        // deja completar las esperas que corren fuera del reloj simulado
        await tester.runAsync(() => Future.delayed(Duration.zero));
      }
    }

    await tester.tap(find.widgetWithText(FilledButton, 'Recemos juntos'));
    await pasar(11);
    expect(a.sonados.length, 3);
    await tester.tap(find.text('Pausar'));
    await pasar(1);
    final resto = a.resto;
    expect(resto, inInclusiveRange(1, 39), reason: 'a mitad de una oración');
    expect(find.text('Continuar'), findsOneWidget);
    expect(find.textContaining('en pausa'), findsOneWidget);
    await pasar(120);
    expect(a.sonados.length, 3, reason: 'dos minutos en pausa: no avanza');
    expect(a.resto, resto, reason: 'queda en el punto exacto');

    await tester.tap(find.text('Continuar'));
    await pasar(1);
    expect(a.sonados.length, 3, reason: 'sigue el mismo audio');
    expect(a.resto, lessThan(resto));
    await pasar(4);
    expect(a.sonados.length, 4, reason: 'y pasa a la oración siguiente');
    expect(a.sonados.toSet().length, 4, reason: 'no empieza otra vez');

    await tester.tap(find.text('Pausar'));
    await pasar(1);
    await tester.tap(find.text('Detener'));
    await pasar(10);
    expect(a.sonados.length, 4);
    expect(find.widgetWithText(FilledButton, 'Recemos juntos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
