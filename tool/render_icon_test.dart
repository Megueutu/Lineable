// Renders the launcher icon into the Android mipmaps and assets/icon.
// Run with: flutter test tool/render_icon_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Brushed-metal background with a Line: three chrome nodes on a blue rail.
void paintIcon(Canvas canvas, double size) {
  final s = size / 1024;
  final rect = Rect.fromLTWH(0, 0, size, size);
  canvas.drawRect(
    rect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1C1D21), Color(0xFF0A0A0B)],
      ).createShader(rect),
  );
  final brush = Paint()..strokeWidth = 1.2 * s;
  final random = math.Random(7);
  for (var y = 0.0; y < size; y += 3 * s) {
    brush.color = Color.fromARGB(
      (random.nextDouble() * 10).round(),
      255,
      255,
      255,
    );
    canvas.drawLine(Offset(0, y), Offset(size, y), brush);
  }
  final nodes = [
    Offset(250 * s, 690 * s),
    Offset(512 * s, 380 * s),
    Offset(774 * s, 640 * s),
  ];
  final rail = Path()
    ..moveTo(nodes[0].dx, nodes[0].dy)
    ..lineTo(nodes[1].dx, nodes[1].dy)
    ..lineTo(nodes[2].dx, nodes[2].dy);
  canvas
    ..drawPath(
      rail,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 46 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF0090FF),
    )
    ..drawLine(
      nodes[0],
      nodes[2],
      Paint()
        ..strokeWidth = 14 * s
        ..color = const Color(0x40FFFFFF),
    );
  const chrome = LinearGradient(
    begin: Alignment(-0.8, -1),
    end: Alignment(0.8, 1),
    colors: [
      Color(0xFFFFFFFF),
      Color(0xFFB8BBC2),
      Color(0xFF6E7179),
      Color(0xFFE4E6EA),
    ],
    stops: [0, 0.4, 0.65, 1],
  );
  for (final c in nodes) {
    final r = 112 * s;
    final node = Rect.fromCircle(center: c, radius: r);
    canvas
      ..drawCircle(c, r + 10 * s, Paint()..color = const Color(0xFF0A0A0B))
      ..drawCircle(c, r, Paint()..shader = chrome.createShader(node))
      ..drawCircle(c, r * 0.42, Paint()..color = const Color(0xFF16171A));
  }
}

Future<void> writeIcon(String path, int size) async {
  final recorder = ui.PictureRecorder();
  paintIcon(Canvas(recorder), size.toDouble());
  final image = await recorder.endRecording().toImage(size, size);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  test('render launcher icons', () async {
    const sizes = {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };
    for (final entry in sizes.entries) {
      await writeIcon(
        'android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png',
        entry.value,
      );
    }
    await writeIcon('assets/icon/icon.png', 1024);
  });
}
