// Cuadros de la apertura del libro del splash, para revisarla a ojo (no corre en CI: `@Tags(['manual'])`).
// flutter test test/book_frames_manual_test.dart --tags manual
@Tags(['manual'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:caldero_app/src/ui/splash_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cuadros del libro', () async {
    final out = Directory('build/book_frames')..createSync(recursive: true);
    const frames = [0.10, 0.20, 0.24, 0.28, 0.32, 0.36, 0.42, 0.50, 0.60, 0.80];
    const s = 300.0;
    // Una tira con todos los cuadros, para verla de una vez
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    canvas.drawRect(Rect.fromLTWH(0, 0, s * 5, s * 2),
        Paint()..color = const Color(0xFF1B1446));
    for (var i = 0; i < frames.length; i++) {
      canvas.save();
      canvas.translate(s * (i % 5), s * (i ~/ 5));
      canvas.clipRect(const Rect.fromLTWH(0, 0, s, s));
      StorybookPainter(intro: frames[i], t: 0.1).paint(canvas, const Size(s, s));
      canvas.restore();
    }
    final img = await rec.endRecording().toImage((s * 5).toInt(), (s * 2).toInt());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('${out.path}/tira.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}
