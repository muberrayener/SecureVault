// Logo PNG'lerini AppLogoPainter'dan üretir.
//
// Çalıştırma:  flutter test tool/generate_branding_test.dart
// Ardından:     dart run flutter_launcher_icons
//               dart run flutter_native_splash:create
//
// Logo değişirse bu üç komut yeniden çalıştırılır.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:securevault/ui/app_logo.dart';

Future<void> _render(String path, int size, AppLogoPainter painter) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  painter.paint(canvas, Size.square(size.toDouble()));
  final image = await recorder.endRecording().toImage(size, size);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes!.buffer.asUint8List());
}

void main() {
  test('marka görsellerini üret', () async {
    // iOS ve eski Android: zeminli, köşeli tam simge. Köşeleri işletim
    // sistemi yuvarlatır; iOS şeffaf köşeleri siyah gösterir.
    await _render(
      'assets/branding/icon.png',
      1024,
      const AppLogoPainter(cornerRadius: 0),
    );
    // Android uyarlanabilir simge ön planı: şeffaf. Sistem simgeyi daire,
    // kare vb. ile kırptığı için kalkan ortadaki güvenli alanda kalmalı.
    await _render(
      'assets/branding/icon_foreground.png',
      1024,
      const AppLogoPainter(withBackground: false, markScale: 0.44),
    );
    // Açılış ekranı: şeffaf, lacivert zemin üzerinde gösterilir. Android 12+
    // görseli daireyle kırptığı için kalkan küçük tutulur.
    await _render(
      'assets/branding/splash.png',
      1152,
      const AppLogoPainter(withBackground: false, markScale: 0.40),
    );
  });
}
