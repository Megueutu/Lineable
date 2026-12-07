import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/graph/graph_scene.dart';
import 'package:material_ui/material_ui.dart';

/// Exposes the visible nodes of a graph to screen readers (TalkBack), one
/// tappable element per node. Canvas painting has no semantics of its own.
///
/// Rebuilt at most every [_throttle] while the layout moves, and only when
/// the platform asked for semantics, so it costs nothing otherwise.
class GraphSemantics extends StatefulWidget {
  const new({
    required this.controller,
    required this.onTap,
    required this.onLongPress,
    super.key,
  });

  final GraphController controller;
  final ValueChanged<int> onTap;
  final ValueChanged<int> onLongPress;

  /// Most nodes announced at once (the closest to the screen centre win).
  static const maxNodes = 150;

  @override
  State<GraphSemantics> createState() => _GraphSemanticsState();
}

const _throttle = Duration(milliseconds: 400);

class _GraphSemanticsState extends State<GraphSemantics> {
  Timer? _timer;
  int _version = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(GraphSemantics old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  void _changed() {
    if (_timer != null || !SemanticsBinding.instance.semanticsEnabled) return;
    _timer = Timer(_throttle, () {
      _timer = null;
      if (mounted) setState(() => _version++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: _NodeSemanticsPainter(
      widget.controller,
      _version,
      widget.onTap,
      widget.onLongPress,
    ),
  );
}

class _NodeSemanticsPainter extends CustomPainter {
  new(this.controller, this.version, this.onTap, this.onLongPress);

  final GraphController controller;
  final int version;
  final ValueChanged<int> onTap;
  final ValueChanged<int> onLongPress;

  @override
  void paint(Canvas canvas, Size size) {}

  @override
  bool shouldRepaint(_NodeSemanticsPainter old) => false;

  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) {
    final cam = controller.camera;
    final scene = controller.scene;
    final ids = controller.index.query(cam.visibleWorld(size));
    final centre = size.center(Offset.zero);
    final points = <int, Offset>{
      for (final i in ids) i: cam.toScreen(controller.nodeWorld(i)),
    };
    final ordered = points.keys.toList()
      ..sort(
        (a, b) => (points[a]! - centre).distanceSquared.compareTo(
          (points[b]! - centre).distanceSquared,
        ),
      );
    final shown = ordered.take(GraphSemantics.maxNodes).toList()
      // Reading order: top to bottom, then left to right.
      ..sort((a, b) {
        final pa = points[a]!;
        final pb = points[b]!;
        final dy = (pa.dy / 44).floor().compareTo((pb.dy / 44).floor());
        return dy != 0 ? dy : pa.dx.compareTo(pb.dx);
      });
    return [
      for (final i in shown)
        CustomPainterSemantics(
          key: ValueKey(scene.nodes[i].key),
          // 44 px target, whatever the zoom.
          rect: Rect.fromCircle(center: points[i]!, radius: 22),
          properties: SemanticsProperties(
            label: scene.nodes[i].title,
            hint: _kindLabel(scene.nodes[i].kind),
            button: true,
            selected: controller.selected == i,
            textDirection: TextDirection.ltr,
            onTap: () => onTap(i),
            onLongPress: () => onLongPress(i),
          ),
        ),
    ];
  };

  @override
  bool shouldRebuildSemantics(_NodeSemanticsPainter old) =>
      old.version != version || old.controller != controller;
}

String _kindLabel(NodeKind kind) => switch (kind) {
  NodeKind.note => 'nota',
  NodeKind.static => 'pasta',
  NodeKind.subspace => 'sub-espaço',
  NodeKind.reference => 'referência',
};
