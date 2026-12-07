import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/design/theme.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/graph/camera.dart';
import 'package:lineable/features/graph/graph_painters.dart';
import 'package:lineable/features/graph/graph_scene.dart';
import 'package:lineable/features/graph/graph_view.dart';
import 'package:lineable/features/graph/layout_engine.dart';
import 'package:material_ui/material_ui.dart';

GraphScene syntheticScene(int n, int e, {int seed = 1}) {
  final random = math.Random(seed);
  final edges = Int32List(e * 2);
  for (var i = 0; i < e; i++) {
    final s = random.nextInt(n);
    edges[i * 2] = s;
    edges[i * 2 + 1] = (s + 1 + random.nextInt(n - 1)) % n;
  }
  return GraphScene(
    nodes: [
      for (var i = 0; i < n; i++)
        SceneNode(
          key: 'n$i',
          title: 'Nota $i',
          kind: NodeKind.note,
          shape: NodeShape.values[i % NodeShape.values.length],
        ),
    ],
    edges: edges,
    lines: [
      SceneLine(
        key: 'l',
        color: const Color(0xFF0090FF),
        nodes: [for (var i = 0; i < 12; i++) i],
      ),
    ],
  );
}

const _style = GraphStyle(
  edge: Color(0x29FFFFFF),
  nodeFill: Color(0xFF16171A),
  nodeStroke: Color(0xB3FFFFFF),
  label: Color(0xFFA1A1AA),
  accent: Color(0xFFC9CBD0),
  selection: Color(0xFFFFFFFF),
);

/// Paints all three layers once, returns the time in microseconds.
int paintFrame(GraphController c, Size size, LabelCache labels) {
  final watch = Stopwatch()..start();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  EdgesPainter(c, _style).paint(canvas, size);
  NodesPainter(c, _style).paint(canvas, size);
  LabelsPainter(c, _style, labels).paint(canvas, size);
  recorder.endRecording().dispose();
  watch.stop();
  return watch.elapsedMicroseconds;
}

void main() {
  testWidgets('tapping a node selects it and reports it', (tester) async {
    final scene = GraphScene(
      nodes: const [
        SceneNode(
          key: 'a',
          title: 'A',
          kind: NodeKind.note,
          shape: NodeShape.circle,
        ),
        SceneNode(
          key: 'b',
          title: 'B',
          kind: NodeKind.note,
          shape: NodeShape.hexagon,
        ),
      ],
      edges: Int32List.fromList([0, 1]),
    );
    final engine = LocalLayoutEngine(
      nodeCount: 2,
      edges: scene.edges,
      layout: GraphLayout.tree,
    );
    final controller = GraphController(scene: scene, engine: engine);
    int? tapped;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: GraphView(
          controller: controller,
          fitPadding: EdgeInsets.zero,
          onNodeTap: (i) => tapped = i,
        ),
      ),
    );
    await tester.pump();
    final screen = controller.camera.toScreen(controller.nodeWorld(1));
    await tester.tapAt(screen);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tapped, 1);
    expect(controller.selected, 1);
    controller.dispose();
    engine.dispose();
  });

  testWidgets('nodes are exposed to screen readers and tappable', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final scene = GraphScene(
      nodes: const [
        SceneNode(
          key: 'a',
          title: 'Ideia',
          kind: NodeKind.note,
          shape: NodeShape.circle,
        ),
        SceneNode(
          key: 'b',
          title: 'Projetos',
          kind: NodeKind.subspace,
          shape: NodeShape.hexagon,
        ),
      ],
      edges: Int32List.fromList([0, 1]),
    );
    final engine = LocalLayoutEngine(
      nodeCount: 2,
      edges: scene.edges,
      layout: GraphLayout.tree,
    );
    final controller = GraphController(scene: scene, engine: engine);
    int? tapped;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: GraphView(
          controller: controller,
          fitPadding: EdgeInsets.zero,
          onNodeTap: (i) => tapped = i,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.semantics.byLabel('Projetos'), findsOne);
    expect(find.semantics.byLabel('Ideia'), findsOne);
    tester.semantics.tap(find.semantics.byLabel('Projetos'));
    expect(tapped, 1);
    handle.dispose();
    controller.dispose();
    engine.dispose();
  });

  testWidgets('frame budget: 2k and 10k nodes paint fast with LOD', (
    tester,
  ) async {
    const size = Size(400, 860);
    for (final (n, e, scale) in [
      (2000, 5000, 1.0),
      (2000, 5000, 0.5),
      (10000, 20000, 0.25),
    ]) {
      final scene = syntheticScene(n, e);
      final engine = LocalLayoutEngine(
        nodeCount: n,
        edges: scene.edges,
        layout: GraphLayout.radial,
      );
      final camera = GraphCamera();
      final c = GraphController(scene: scene, engine: engine, camera: camera);
      camera.fit(c.index.bounds(), size);
      camera.zoomAt(size.center(Offset.zero), scale / camera.scale);
      final labels = LabelCache();
      paintFrame(c, size, labels); // warm caches
      var total = 0;
      const frames = 10;
      for (var f = 0; f < frames; f++) {
        camera.panBy(const Offset(3, 2));
        total += paintFrame(c, size, labels);
      }
      final ms = total / frames / 1000;
      // ignore: avoid_print, benchmark output
      print(
        'paint $n nodes @${camera.scale.toStringAsFixed(2)}: '
        '${ms.toStringAsFixed(2)} ms/frame',
      );
      expect(ms, lessThan(16));
      c.dispose();
      engine.dispose();
    }
  }, tags: 'benchmark');
}
