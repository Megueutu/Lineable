import 'dart:math' as math;
import 'dart:typed_data';

/// Deterministic layouts (`spec.md` §3.6): no continuous simulation.
///
/// Both build a BFS forest from the highest-degree nodes so hubs end up at
/// the roots/center; disconnected components are placed side by side.
abstract final class StaticLayouts {
  static List<List<int>> _adjacency(int n, Int32List edges) {
    final adj = List.generate(n, (_) => <int>[]);
    for (var k = 0; k + 1 < edges.length; k += 2) {
      final s = edges[k];
      final t = edges[k + 1];
      if (s == t) continue;
      adj[s].add(t);
      adj[t].add(s);
    }
    return adj;
  }

  /// Levels (lists of node indices) per BFS tree, roots first.
  static List<List<List<int>>> _forest(int n, Int32List edges) {
    final adj = _adjacency(n, edges);
    final order = List.generate(n, (i) => i)
      ..sort((a, b) => adj[b].length.compareTo(adj[a].length));
    final seen = Uint8List(n);
    final trees = <List<List<int>>>[];
    for (final root in order) {
      if (seen[root] == 1) continue;
      seen[root] = 1;
      final levels = <List<int>>[
        [root],
      ];
      while (true) {
        final next = <int>[];
        for (final node in levels.last) {
          for (final m in adj[node]) {
            if (seen[m] == 0) {
              seen[m] = 1;
              next.add(m);
            }
          }
        }
        if (next.isEmpty) break;
        levels.add(next);
      }
      trees.add(levels);
    }
    return trees;
  }

  /// Top-down tree: one row per BFS level.
  static Float32List tree(
    int n,
    Int32List edges, {
    double dx = 90,
    double dy = 110,
  }) {
    final out = Float32List(n * 2);
    var x0 = 0.0;
    for (final levels in _forest(n, edges)) {
      final width = levels.map((l) => l.length).reduce(math.max) * dx;
      for (var depth = 0; depth < levels.length; depth++) {
        final level = levels[depth];
        final start = x0 + (width - level.length * dx) / 2;
        for (var i = 0; i < level.length; i++) {
          out[level[i] * 2] = start + i * dx;
          out[level[i] * 2 + 1] = depth * dy;
        }
      }
      x0 += width + dx;
    }
    return out;
  }

  /// Concentric rings: one ring per BFS level around the main hub.
  static Float32List radial(int n, Int32List edges, {double ring = 110}) {
    final out = Float32List(n * 2);
    var cx = 0.0;
    for (final levels in _forest(n, edges)) {
      final radius = (levels.length - 1) * ring;
      for (var depth = 0; depth < levels.length; depth++) {
        final level = levels[depth];
        final r = depth * ring;
        for (var i = 0; i < level.length; i++) {
          final a = 2 * math.pi * i / level.length + depth * 0.4;
          out[level[i] * 2] = cx + radius + r * math.cos(a);
          out[level[i] * 2 + 1] = r * math.sin(a);
        }
      }
      cx += radius * 2 + ring * 1.5;
    }
    return out;
  }
}
