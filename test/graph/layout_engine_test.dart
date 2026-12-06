import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/graph/layout_engine.dart';
import 'package:lineable/features/graph/static_layouts.dart';

void main() {
  final edges = Int32List.fromList([0, 1, 1, 2, 2, 3, 3, 0, 0, 4]);

  test('isolate engine streams frames until it settles', () async {
    final engine = await IsolateLayoutEngine.start(
      nodeCount: 5,
      edges: edges,
      layout: GraphLayout.force,
    );
    var frames = 0;
    final settled = Completer<void>();
    engine.addListener(() {
      frames++;
      if (!engine.running && !settled.isCompleted) settled.complete();
    });
    await settled.future.timeout(const Duration(seconds: 10));
    expect(frames, greaterThan(5));
    expect(engine.positions.length, 10);
    expect(engine.positions.every((v) => v.isFinite), isTrue);

    engine.pin(4, const Offset(300, 300));
    expect(engine.positions[8], 300);
    engine.dispose();
  });

  test('static layouts place every node', () {
    final tree = StaticLayouts.tree(6, edges);
    final radial = StaticLayouts.radial(6, edges);
    expect(tree.length, 12);
    // Node 5 is isolated: its own component, to the right of the first.
    expect(tree[10], greaterThan(tree[0]));
    expect(radial.every((v) => v.isFinite), isTrue);
    // The hub (0, degree 3) is the root at depth 0.
    expect(tree[1], 0);
  });
}
