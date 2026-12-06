import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Uniform grid over node positions for viewport culling and touch hit-tests.
/// Rebuilt per frame of the simulation in O(n); queries touch only the cells
/// overlapping the area (`tech.md` §3.2 — a grid gives the same win as a
/// quadtree for points with bounded radius, with simpler code).
class SpatialIndex {
  new(this.positions, {this.cellSize = 96}) {
    _build();
  }

  final Float32List positions;
  final double cellSize;
  final _cells = <int, List<int>>{};

  int get count => positions.length ~/ 2;

  static int _key(int cx, int cy) => (cx + 32768) << 16 | (cy + 32768) & 0xFFFF;

  void _build() {
    for (var i = 0; i < count; i++) {
      final cx = (positions[i * 2] / cellSize).floor();
      final cy = (positions[i * 2 + 1] / cellSize).floor();
      (_cells[_key(cx, cy)] ??= <int>[]).add(i);
    }
  }

  /// Indices of nodes inside [rect] (world), inflated by [margin].
  List<int> query(Rect rect, {double margin = 0}) {
    final r = rect.inflate(margin);
    final out = <int>[];
    final x0 = (r.left / cellSize).floor();
    final x1 = (r.right / cellSize).floor();
    final y0 = (r.top / cellSize).floor();
    final y1 = (r.bottom / cellSize).floor();
    if ((x1 - x0 + 1) * (y1 - y0 + 1) > _cells.length) {
      // Zoomed far out: scanning every node is cheaper than every cell.
      for (var i = 0; i < count; i++) {
        if (r.contains(Offset(positions[i * 2], positions[i * 2 + 1]))) {
          out.add(i);
        }
      }
      return out;
    }
    for (var cx = x0; cx <= x1; cx++) {
      for (var cy = y0; cy <= y1; cy++) {
        final cell = _cells[_key(cx, cy)];
        if (cell == null) continue;
        for (final i in cell) {
          if (r.contains(Offset(positions[i * 2], positions[i * 2 + 1]))) {
            out.add(i);
          }
        }
      }
    }
    return out;
  }

  /// Closest node to [point] within [radius] (world), or -1.
  int nearest(Offset point, double radius) {
    var best = -1;
    var bestDist = radius * radius;
    for (final i in query(Rect.fromCircle(center: point, radius: radius))) {
      final dx = positions[i * 2] - point.dx;
      final dy = positions[i * 2 + 1] - point.dy;
      final d = dx * dx + dy * dy;
      if (d <= bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return best;
  }

  /// Bounding box of all nodes.
  Rect bounds() {
    if (count == 0) return Rect.zero;
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = -double.infinity;
    var maxY = -double.infinity;
    for (var i = 0; i < count; i++) {
      final x = positions[i * 2];
      final y = positions[i * 2 + 1];
      if (x < minX) minX = x;
      if (y < minY) minY = y;
      if (x > maxX) maxX = x;
      if (y > maxY) maxY = y;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }
}
