import 'dart:math' as math;

import 'package:lineable/domain/models.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the outline of a node shape centered at [c] with half-size [r]
/// (`spec.md` §3.7). Shared by the graph painter and UI icons.
Path nodeShapePath(NodeShape shape, Offset c, double r) {
  switch (shape) {
    case NodeShape.circle:
      return Path()..addOval(Rect.fromCircle(center: c, radius: r));
    case NodeShape.roundedSquare:
      return Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCircle(center: c, radius: r * 0.9),
          Radius.circular(r * 0.5),
        ),
      );
    case NodeShape.hexagon:
      return _polygon(c, r, 6, -math.pi / 2);
    case NodeShape.diamond:
      return _polygon(c, r * 1.1, 4, -math.pi / 2);
    case NodeShape.triangle:
      return _polygon(Offset(c.dx, c.dy + r * 0.15), r * 1.15, 3, -math.pi / 2);
    case NodeShape.star:
      final path = Path();
      for (var i = 0; i < 10; i++) {
        final radius = i.isEven ? r * 1.1 : r * 0.5;
        final angle = -math.pi / 2 + i * math.pi / 5;
        final p = c + Offset(math.cos(angle), math.sin(angle)) * radius;
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      return path..close();
  }
}

Path _polygon(Offset c, double r, int sides, double start) {
  final path = Path();
  for (var i = 0; i < sides; i++) {
    final angle = start + i * 2 * math.pi / sides;
    final p = c + Offset(math.cos(angle), math.sin(angle)) * r;
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

/// Small icon of a node shape (lists, pickers).
class NodeShapeIcon extends StatelessWidget {
  const new({
    required this.shape,
    required this.color,
    super.key,
    this.size = 12,
    this.filled = false,
  });

  final NodeShape shape;
  final Color color;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _ShapePainter(shape, color, filled),
  );
}

class _ShapePainter extends CustomPainter {
  const new(this.shape, this.color, this.filled);

  final NodeShape shape;
  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2 - 1;
    canvas.drawPath(
      nodeShapePath(shape, size.center(Offset.zero), r),
      Paint()
        ..color = color
        ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(_ShapePainter old) =>
      old.shape != shape || old.color != color || old.filled != filled;
}
