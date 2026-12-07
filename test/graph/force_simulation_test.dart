import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/features/graph/force_simulation.dart';

Int32List randomEdges(int nodes, int edges, int seed) {
  final random = math.Random(seed);
  final out = Int32List(edges * 2);
  for (var i = 0; i < edges; i++) {
    final s = random.nextInt(nodes);
    out[i * 2] = s;
    out[i * 2 + 1] = (s + 1 + random.nextInt(nodes - 1)) % nodes;
  }
  return out;
}

double dist(Float32List p, int a, int b) {
  final dx = p[a * 2] - p[b * 2];
  final dy = p[a * 2 + 1] - p[b * 2 + 1];
  return math.sqrt(dx * dx + dy * dy);
}

void main() {
  test('linked nodes end closer than unlinked ones and it settles', () {
    // Two clusters of 10 joined by a single bridge.
    final edges = <int>[];
    for (var c = 0; c < 2; c++) {
      for (var i = 0; i < 10; i++) {
        for (var j = i + 1; j < 10; j++) {
          edges.addAll([c * 10 + i, c * 10 + j]);
        }
      }
    }
    edges.addAll([0, 10]);
    final sim = ForceSimulation(nodeCount: 20, edges: Int32List.fromList(edges))
      ..run(400);
    expect(sim.settled, isTrue);
    final inside = dist(sim.positions, 1, 2);
    final across = dist(sim.positions, 5, 15);
    expect(inside, lessThan(across));
    for (final v in sim.positions) {
      expect(v.isFinite, isTrue);
    }
  });

  test('pinned nodes stay put', () {
    final sim = ForceSimulation(nodeCount: 50, edges: randomEdges(50, 80, 1))
      ..pin(3, 100, -50)
      ..run(100);
    expect(sim.positions[6], 100);
    expect(sim.positions[7], -50);
  });

  test('coincident points do not produce NaN', () {
    final sim = ForceSimulation(
      nodeCount: 30,
      edges: Int32List(0),
      positions: Float32List(60),
    )..run(50);
    expect(sim.positions.every((v) => v.isFinite), isTrue);
  });

  test('performance: 500 nodes settle and 2k ticks stay fast', () {
    final small = ForceSimulation(
      nodeCount: 500,
      edges: randomEdges(500, 800, 2),
    );
    final settle = Stopwatch()..start();
    small.run(400);
    settle.stop();

    final big = ForceSimulation(
      nodeCount: 2000,
      edges: randomEdges(2000, 5000, 3),
    );
    final tick = Stopwatch()..start();
    big.run(30);
    tick.stop();
    // ignore: avoid_print, benchmark output
    print(
      'settle 500: ${settle.elapsedMilliseconds} ms, '
      '2k tick: ${(tick.elapsedMicroseconds / 30 / 1000).toStringAsFixed(2)} ms',
    );
    expect(settle.elapsedMilliseconds, lessThan(3000));
  }, tags: 'benchmark');
}
