import 'dart:math' as math;
import 'dart:typed_data';

/// Force-directed layout in the style of d3-force: link springs, many-body
/// repulsion approximated with Barnes–Hut (O(n log n)), centering, and an
/// `alpha` that cools until the layout settles (`tech.md` §3.3).
///
/// Pure Dart and allocation-light so it runs in an isolate; positions live
/// in a flat `[x0, y0, x1, y1, …]` [Float32List].
class ForceSimulation {
  new({
    required this.nodeCount,
    required Int32List edges,
    Float32List? positions,
    this.linkDistance = 70,
    this.charge = -160,
    this.theta = 0.9,
    this.velocityDecay = 0.6,
  }) : _edges = edges,
       positions = positions ?? phyllotaxis(nodeCount),
       _velocity = Float32List(nodeCount * 2),
       _pinned = Uint8List(nodeCount),
       _degree = Int32List(nodeCount) {
    for (var i = 0; i < edges.length; i++) {
      _degree[edges[i]]++;
    }
  }

  /// Initial spiral used by d3 when no positions are known.
  static Float32List phyllotaxis(int count, {double radius = 12}) {
    final out = Float32List(count * 2);
    final angle = math.pi * (3 - math.sqrt(5));
    for (var i = 0; i < count; i++) {
      final r = radius * math.sqrt(0.5 + i);
      out[i * 2] = r * math.cos(i * angle);
      out[i * 2 + 1] = r * math.sin(i * angle);
    }
    return out;
  }

  final int nodeCount;

  /// Pairs of node indices `[s0, t0, s1, t1, …]`.
  final Int32List _edges;

  /// Flat positions, mutated in place by [tick].
  final Float32List positions;
  final Float32List _velocity;
  final Uint8List _pinned;
  final Int32List _degree;

  final double linkDistance;
  final double charge;
  final double theta;
  final double velocityDecay;

  double alpha = 1;
  double alphaTarget = 0;
  static const alphaMin = 0.001;
  static final double alphaDecay = 1 - math.pow(alphaMin, 1 / 300).toDouble();

  bool get settled => alpha < alphaMin && alphaTarget == 0;

  /// Keeps node [i] at (x, y) (dragging).
  void pin(int i, double x, double y) {
    _pinned[i] = 1;
    positions[i * 2] = x;
    positions[i * 2 + 1] = y;
    _velocity[i * 2] = 0;
    _velocity[i * 2 + 1] = 0;
  }

  void unpin(int i) => _pinned[i] = 0;

  /// Wakes the simulation (after a drag or a graph change).
  void reheat([double value = 0.3]) => alpha = math.max(alpha, value);

  /// Runs [count] ticks (or until settled).
  void run(int count) {
    for (var i = 0; i < count && !settled; i++) {
      tick();
    }
  }

  void tick() {
    alpha += (alphaTarget - alpha) * alphaDecay;
    _applyLinks();
    _applyCharge();
    final keep = 1 - velocityDecay;
    var cx = 0.0;
    var cy = 0.0;
    for (var i = 0; i < nodeCount; i++) {
      final ix = i * 2;
      if (_pinned[i] == 1) {
        _velocity[ix] = 0;
        _velocity[ix + 1] = 0;
      } else {
        _velocity[ix] *= keep;
        _velocity[ix + 1] *= keep;
        positions[ix] += _velocity[ix];
        positions[ix + 1] += _velocity[ix + 1];
      }
      cx += positions[ix];
      cy += positions[ix + 1];
    }
    // Centering: shift the mean to the origin (does not touch velocity).
    if (nodeCount > 0) {
      cx /= nodeCount;
      cy /= nodeCount;
      for (var i = 0; i < nodeCount; i++) {
        if (_pinned[i] == 1) continue;
        positions[i * 2] -= cx;
        positions[i * 2 + 1] -= cy;
      }
    }
  }

  void _applyLinks() {
    final e = _edges;
    for (var k = 0; k + 1 < e.length; k += 2) {
      final s = e[k];
      final t = e[k + 1];
      if (s == t) continue;
      var dx =
          positions[t * 2] +
          _velocity[t * 2] -
          positions[s * 2] -
          _velocity[s * 2];
      var dy =
          positions[t * 2 + 1] +
          _velocity[t * 2 + 1] -
          positions[s * 2 + 1] -
          _velocity[s * 2 + 1];
      if (dx == 0 && dy == 0) {
        dx = _jiggle(k);
        dy = _jiggle(k + 1);
      }
      final dist = math.sqrt(dx * dx + dy * dy);
      final strength = 1 / math.min(_degree[s], _degree[t]);
      final l = (dist - linkDistance) / dist * alpha * strength;
      dx *= l;
      dy *= l;
      final bias = _degree[s] / (_degree[s] + _degree[t]);
      _velocity[t * 2] -= dx * bias;
      _velocity[t * 2 + 1] -= dy * bias;
      _velocity[s * 2] += dx * (1 - bias);
      _velocity[s * 2 + 1] += dy * (1 - bias);
    }
  }

  // --------------------------------------------------------- Barnes–Hut

  // Flat quadtree pool: per cell x0, y0, size, mass, cx, cy, first child
  // (4 consecutive cells, -1 for leaves) and leaf point (-1 if empty).
  Float64List _cellGeo = Float64List(0);
  Int32List _cellChild = Int32List(0);
  Int32List _cellPoint = Int32List(0);
  int _cells = 0;

  void _ensureCapacity(int cells) {
    if (_cellChild.length >= cells) return;
    final size = math.max(cells, _cellChild.length * 2);
    _cellGeo = Float64List(size * 6)..setAll(0, _cellGeo);
    _cellChild = Int32List(size)..setAll(0, _cellChild);
    _cellPoint = Int32List(size)..setAll(0, _cellPoint);
  }

  int _newCell(double x0, double y0, double size) {
    _ensureCapacity(_cells + 1);
    final c = _cells++;
    final g = c * 6;
    _cellGeo[g] = x0;
    _cellGeo[g + 1] = y0;
    _cellGeo[g + 2] = size;
    _cellGeo[g + 3] = 0;
    _cellGeo[g + 4] = 0;
    _cellGeo[g + 5] = 0;
    _cellChild[c] = -1;
    _cellPoint[c] = -1;
    return c;
  }

  void _applyCharge() {
    if (nodeCount < 2) return;
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = -double.infinity;
    var maxY = -double.infinity;
    for (var i = 0; i < nodeCount; i++) {
      final x = positions[i * 2];
      final y = positions[i * 2 + 1];
      if (x < minX) minX = x;
      if (y < minY) minY = y;
      if (x > maxX) maxX = x;
      if (y > maxY) maxY = y;
    }
    final size = math.max(maxX - minX, maxY - minY) + 1;
    _cells = 0;
    _ensureCapacity(nodeCount * 4 + 8);
    final root = _newCell(minX, minY, size);
    for (var i = 0; i < nodeCount; i++) {
      _insert(root, i, 0);
    }
    _accumulate(root);
    final strength = charge * alpha;
    for (var i = 0; i < nodeCount; i++) {
      _applyFrom(root, i, strength);
    }
  }

  void _insert(int cell, int point, int depth) {
    var c = cell;
    var d = depth;
    while (true) {
      if (_cellChild[c] == -1) {
        if (_cellPoint[c] == -1) {
          _cellPoint[c] = point;
          return;
        }
        if (d > 40) {
          // Coincident points: chain them in the leaf.
          _chain(c, point);
          return;
        }
        _split(c);
      }
      final g = c * 6;
      final half = _cellGeo[g + 2] / 2;
      final right = positions[point * 2] >= _cellGeo[g] + half ? 1 : 0;
      final bottom = positions[point * 2 + 1] >= _cellGeo[g + 1] + half ? 2 : 0;
      c = _cellChild[c] + right + bottom;
      d++;
    }
  }

  // Extra points sharing a leaf (rare) are stored in a side map.
  final _overflow = <int, List<int>>{};

  void _chain(int cell, int point) => (_overflow[cell] ??= <int>[]).add(point);

  void _split(int c) {
    final g = c * 6;
    final x0 = _cellGeo[g];
    final y0 = _cellGeo[g + 1];
    final half = _cellGeo[g + 2] / 2;
    final first = _newCell(x0, y0, half);
    _newCell(x0 + half, y0, half);
    _newCell(x0, y0 + half, half);
    _newCell(x0 + half, y0 + half, half);
    _cellChild[c] = first;
    final existing = _cellPoint[c];
    _cellPoint[c] = -1;
    final right = positions[existing * 2] >= x0 + half ? 1 : 0;
    final bottom = positions[existing * 2 + 1] >= y0 + half ? 2 : 0;
    final target = first + right + bottom;
    _cellPoint[target] = existing;
  }

  void _accumulate(int root) {
    // Post-order without recursion: cells are created parent-before-child,
    // so walking the pool backwards visits children first.
    for (var c = _cells - 1; c >= 0; c--) {
      final g = c * 6;
      if (_cellChild[c] == -1) {
        final p = _cellPoint[c];
        if (p == -1) continue;
        var mass = 1.0;
        var sx = positions[p * 2];
        var sy = positions[p * 2 + 1];
        final extra = _overflow[c];
        if (extra != null) {
          for (final q in extra) {
            mass++;
            sx += positions[q * 2];
            sy += positions[q * 2 + 1];
          }
        }
        _cellGeo[g + 3] = mass;
        _cellGeo[g + 4] = sx / mass;
        _cellGeo[g + 5] = sy / mass;
      } else {
        var mass = 0.0;
        var sx = 0.0;
        var sy = 0.0;
        final first = _cellChild[c];
        for (var k = 0; k < 4; k++) {
          final cg = (first + k) * 6;
          final m = _cellGeo[cg + 3];
          if (m == 0) continue;
          mass += m;
          sx += _cellGeo[cg + 4] * m;
          sy += _cellGeo[cg + 5] * m;
        }
        _cellGeo[g + 3] = mass;
        if (mass > 0) {
          _cellGeo[g + 4] = sx / mass;
          _cellGeo[g + 5] = sy / mass;
        }
      }
    }
    _overflow.clear();
    assert(root == 0, 'root is the first cell');
  }

  final _stack = <int>[];

  void _applyFrom(int root, int i, double strength) {
    final x = positions[i * 2];
    final y = positions[i * 2 + 1];
    final theta2 = theta * theta;
    _stack
      ..clear()
      ..add(root);
    while (_stack.isNotEmpty) {
      final c = _stack.removeLast();
      final g = c * 6;
      final mass = _cellGeo[g + 3];
      if (mass == 0) continue;
      var dx = _cellGeo[g + 4] - x;
      var dy = _cellGeo[g + 5] - y;
      var l = dx * dx + dy * dy;
      final w = _cellGeo[g + 2];
      final leaf = _cellChild[c] == -1;
      if (leaf || w * w / theta2 < l) {
        if (leaf && _cellPoint[c] == i && mass == 1) continue;
        if (dx == 0) {
          dx = _jiggle(i);
          l += dx * dx;
        }
        if (dy == 0) {
          dy = _jiggle(i + 1);
          l += dy * dy;
        }
        if (l < 1) l = math.sqrt(l);
        final f = strength * mass / l;
        _velocity[i * 2] += dx * f;
        _velocity[i * 2 + 1] += dy * f;
        continue;
      }
      final first = _cellChild[c];
      _stack
        ..add(first)
        ..add(first + 1)
        ..add(first + 2)
        ..add(first + 3);
    }
  }

  static double _jiggle(int seed) =>
      ((seed * 2654435761) % 1000 / 1000 - 0.5) * 1e-6;
}
