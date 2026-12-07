import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lineable/design/format.dart';
import 'package:lineable/features/graph/camera.dart';
import 'package:lineable/features/graph/graph_painters.dart';
import 'package:lineable/features/graph/graph_scene.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// PNG previews of Space graphs for the home carousel (`tech.md` §4): drawn
/// when leaving a Space, so the home never mounts live graphs.
class SpacePreviews {
  new(this.directory);

  final Directory directory;

  /// Preview size in logical px (rendered at 2x).
  static const size = Size(270, 150);

  File fileFor(String spacePath) =>
      File(p.join(directory.path, '${stableHash(spacePath)}.png'));

  Future<void> save(String spacePath, GraphController source) async {
    if (source.scene.nodes.isEmpty) return;
    // Own camera so the user's zoom does not leak into the preview.
    final camera = GraphCamera()..fit(source.index.bounds(), size, padding: 18);
    final c = GraphController(
      scene: source.scene,
      engine: source.engine,
      camera: camera,
    );
    const style = GraphStyle(
      edge: Color(0x33FFFFFF),
      nodeFill: Color(0xFF16171A),
      nodeStroke: Color(0xB3FFFFFF),
      label: Color(0x00000000),
      accent: Color(0xFFC9CBD0),
      selection: Color(0x00000000),
    );
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(2);
    EdgesPainter(c, style).paint(canvas, size);
    NodesPainter(c, style).paint(canvas, size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (size.width * 2).round(),
      (size.height * 2).round(),
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    image.dispose();
    c.dispose();
    if (bytes == null) return;
    await directory.create(recursive: true);
    final file = fileFor(spacePath);
    await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
    await FileImage(file).evict();
  }
}

/// Null in tests (no previews written).
final spacePreviewsProvider = FutureProvider<SpacePreviews?>((ref) async {
  final support = await getApplicationSupportDirectory();
  return SpacePreviews(Directory(p.join(support.path, 'previews')));
});
