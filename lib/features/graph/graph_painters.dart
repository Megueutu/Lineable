import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:lineable/design/node_shapes.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/graph/graph_scene.dart';
import 'package:material_ui/material_ui.dart';

/// Level of detail by zoom (`tech.md` §3.2).
enum GraphDetail { points, shapes, full }

GraphDetail detailFor(double scale) => scale < 0.4
    ? GraphDetail.points
    : scale < 0.8
    ? GraphDetail.shapes
    : GraphDetail.full;

/// Colors used by the graph painters (from the design tokens).
@immutable
class GraphStyle {
  const new({
    required this.edge,
    required this.nodeFill,
    required this.nodeStroke,
    required this.label,
    required this.accent,
    required this.selection,
  });

  final Color edge;
  final Color nodeFill;
  final Color nodeStroke;
  final Color label;
  final Color accent;
  final Color selection;

  @override
  bool operator ==(Object other) =>
      other is GraphStyle &&
      other.edge == edge &&
      other.nodeFill == nodeFill &&
      other.nodeStroke == nodeStroke &&
      other.label == label &&
      other.accent == accent &&
      other.selection == selection;

  @override
  int get hashCode =>
      Object.hash(edge, nodeFill, nodeStroke, label, accent, selection);
}

/// Node radius on screen for a zoom level.
double nodeRadius(double scale) => (9 * math.sqrt(scale)).clamp(3.5, 15);

abstract class _GraphPainter extends CustomPainter {
  new(this.controller, this.style) : super(repaint: controller);

  final GraphController controller;
  final GraphStyle style;

  /// Visible node indices for this frame (screen rect inflated a bit).
  List<int> visible(Size size) => controller.index.query(
    controller.camera.visibleWorld(size),
    margin: 40 / controller.camera.scale,
  );

  Set<int>? focusedNodes() {
    final f = controller.focusedLine;
    if (f == null) return null;
    return controller.scene.lines[f].nodes.toSet();
  }

  @override
  bool shouldRepaint(covariant _GraphPainter old) =>
      old.controller != controller || old.style != style;
}

/// Layer 1: edges, then Line rails on top.
class EdgesPainter extends _GraphPainter {
  new(super.controller, super.style);

  final _neutral = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final _rail = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    final cam = controller.camera;
    final p = controller.positions;
    final s = cam.scale;
    final ox = cam.offset.dx;
    final oy = cam.offset.dy;
    final view = (Offset.zero & size).inflate(20);
    final detail = detailFor(s);
    final focus = controller.focusedLine;

    if (detail != GraphDetail.points) {
      final edges = controller.scene.edges;
      final path = Path();
      for (var k = 0; k + 1 < edges.length; k += 2) {
        final a = edges[k] * 2;
        final b = edges[k + 1] * 2;
        final x1 = p[a] * s + ox;
        final y1 = p[a + 1] * s + oy;
        final x2 = p[b] * s + ox;
        final y2 = p[b + 1] * s + oy;
        if (math.max(x1, x2) < view.left ||
            math.min(x1, x2) > view.right ||
            math.max(y1, y2) < view.top ||
            math.min(y1, y2) > view.bottom) {
          continue;
        }
        path
          ..moveTo(x1, y1)
          ..lineTo(x2, y2);
      }
      canvas.drawPath(
        path,
        _neutral
          ..color = style.edge.withValues(
            alpha: focus == null ? 1 : 1 - 0.75 * controller.focusProgress,
          )
          ..strokeWidth = (1.2 * math.sqrt(s)).clamp(0.6, 1.6),
      );
    }

    final lines = controller.scene.lines;
    for (var l = 0; l < lines.length; l++) {
      final line = lines[l];
      if (line.nodes.length < 2) continue;
      final dim = focus != null && focus != l;
      final path = Path();
      for (var i = 0; i < line.nodes.length; i++) {
        final n = line.nodes[i] * 2;
        final x = p[n] * s + ox;
        final y = p[n + 1] * s + oy;
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        _rail
          ..color = line.color.withValues(alpha: dim ? 0.18 : 0.9)
          ..strokeWidth =
              (focus == l ? 4.0 : 2.6) * math.sqrt(s).clamp(0.6, 1.4),
      );
    }
  }
}

/// Layer 2: nodes (shapes, Line ring segments, selection).
class NodesPainter extends _GraphPainter {
  new(super.controller, super.style);

  final _fill = Paint();
  final _stroke = Paint()..style = PaintingStyle.stroke;
  final _points = Paint()
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final cam = controller.camera;
    final scene = controller.scene;
    final p = controller.positions;
    final s = cam.scale;
    final ids = visible(size);
    final focus = focusedNodes();

    if (detailFor(s) == GraphDetail.points) {
      final raw = Float32List(ids.length * 2);
      for (var k = 0; k < ids.length; k++) {
        raw[k * 2] = p[ids[k] * 2] * s + cam.offset.dx;
        raw[k * 2 + 1] = p[ids[k] * 2 + 1] * s + cam.offset.dy;
      }
      canvas.drawRawPoints(
        ui.PointMode.points,
        raw,
        _points
          ..color = style.nodeStroke
          ..strokeWidth = math.max(2.5, 10 * s),
      );
      return;
    }

    final r = nodeRadius(s);
    for (final i in ids) {
      final node = scene.nodes[i];
      final c = Offset(
        p[i * 2] * s + cam.offset.dx,
        p[i * 2 + 1] * s + cam.offset.dy,
      );
      final dim = focus != null && !focus.contains(i);
      final alpha = dim ? 1 - 0.75 * controller.focusProgress : 1.0;
      final color = node.color ?? style.nodeStroke;
      final shape = nodeShapePath(node.shape, c, r);
      canvas
        ..drawPath(
          shape,
          _fill..color = style.nodeFill.withValues(alpha: alpha),
        )
        ..drawPath(
          shape,
          _stroke
            ..color = color.withValues(alpha: alpha)
            ..strokeWidth = node.kind == NodeKind.reference ? 1 : 1.6,
        );
      if (node.color != null) {
        canvas.drawCircle(
          c,
          r * 0.38,
          _fill..color = node.color!.withValues(alpha: alpha),
        );
      }
      final rings = scene.ringColors[i];
      if (rings.isNotEmpty && !dim) _drawRing(canvas, c, r + 3.5, rings);
      if (controller.selected == i) {
        canvas.drawCircle(
          c,
          r + 8,
          _stroke
            ..color = style.selection
            ..strokeWidth = 1.5,
        );
      }
    }
  }

  void _drawRing(Canvas canvas, Offset c, double radius, List<Color> colors) {
    final rect = Rect.fromCircle(center: c, radius: radius);
    final sweep = 2 * math.pi / colors.length;
    const gap = 0.18;
    for (var k = 0; k < colors.length; k++) {
      canvas.drawArc(
        rect,
        -math.pi / 2 + k * sweep + (colors.length > 1 ? gap / 2 : 0),
        sweep - (colors.length > 1 ? gap : 0),
        false,
        _stroke
          ..color = colors[k]
          ..strokeWidth = 2.2,
      );
    }
  }
}

/// Layer 3: labels as cached paragraphs drawn in screen space (sharp text at
/// any zoom). Only at full detail, plus the selected node at mid detail.
class LabelsPainter extends _GraphPainter {
  new(super.controller, super.style, this.cache, {LabelCache? numbers})
    : numbers = numbers ?? _numbers;

  final LabelCache cache;

  /// Paragraphs for order badges (small, bold).
  final LabelCache numbers;
  static final _numbers = LabelCache(maxWidth: 16, fontSize: 9.5, weight: 700);

  @override
  void paint(Canvas canvas, Size size) {
    final cam = controller.camera;
    final s = cam.scale;
    final detail = detailFor(s);
    if (detail == GraphDetail.points) return;
    final focus = focusedNodes();
    final r = nodeRadius(s);
    final p = controller.positions;
    final ids = detail == GraphDetail.full
        ? visible(size)
        : [?controller.selected, ...?focus];
    for (final i in ids) {
      final dim = focus != null && !focus.contains(i);
      if (dim && detail != GraphDetail.full) continue;
      final paragraph = cache.get(
        i,
        controller.scene.nodes[i].title,
        style.label.withValues(alpha: dim ? 0.3 : 1),
      );
      final c = Offset(
        p[i * 2] * s + cam.offset.dx,
        p[i * 2 + 1] * s + cam.offset.dy,
      );
      canvas.drawParagraph(
        paragraph,
        Offset(c.dx - paragraph.width / 2, c.dy + r + 5),
      );
    }
    _drawOrder(canvas, r);
  }

  final _badge = Paint();

  /// Numbers the nodes of the focused Line in its color (`spec.md` §5.2).
  void _drawOrder(Canvas canvas, double r) {
    final f = controller.focusedLine;
    if (f == null) return;
    final cam = controller.camera;
    final p = controller.positions;
    final line = controller.scene.lines[f];
    final seen = <int>{};
    for (var k = 0; k < line.nodes.length; k++) {
      final i = line.nodes[k];
      if (!seen.add(i)) continue;
      final c = Offset(
        p[i * 2] * cam.scale + cam.offset.dx,
        p[i * 2 + 1] * cam.scale + cam.offset.dy,
      );
      final center = c + Offset(r * 0.9, -r * 0.9);
      canvas.drawCircle(center, 8, _badge..color = line.color);
      final number = numbers.get(k, '${k + 1}', const Color(0xFF0B0B0C));
      canvas.drawParagraph(
        number,
        center - Offset(number.width / 2, number.height / 2),
      );
    }
  }
}

/// LRU of laid-out label paragraphs (~500), keyed by node and look.
class LabelCache {
  new({
    this.capacity = 500,
    this.maxWidth = 120,
    this.fontSize = 11.5,
    this.weight = 500,
  });

  final int capacity;
  final double maxWidth;
  final double fontSize;
  final double weight;
  final _entries = <(int, String, Color), ui.Paragraph>{};

  ui.Paragraph get(int node, String title, Color color) {
    final key = (node, title, color);
    final hit = _entries.remove(key);
    if (hit != null) return _entries[key] = hit;
    final builder =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(
              textAlign: TextAlign.center,
              maxLines: 2,
              ellipsis: '…',
              fontFamily: Fonts.ui,
              fontSize: fontSize,
              height: 1.2,
            ),
          )
          ..pushStyle(
            ui.TextStyle(
              color: color,
              fontVariations: [FontVariation.weight(weight)],
            ),
          )
          ..addText(title);
    final paragraph = builder.build()
      ..layout(ui.ParagraphConstraints(width: maxWidth));
    if (_entries.length >= capacity) _entries.remove(_entries.keys.first);
    return _entries[key] = paragraph;
  }

  void clear() => _entries.clear();
}
