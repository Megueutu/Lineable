import 'package:flutter/gestures.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/features/graph/graph_painters.dart';
import 'package:lineable/features/graph/graph_scene.dart';
import 'package:lineable/features/graph/graph_semantics.dart';
import 'package:material_ui/material_ui.dart';

/// Interactive graph canvas: layered painters (each in its own
/// [RepaintBoundary]) driven by a [GraphController], with an own camera for
/// pan, pinch-zoom, tap, long-press and node dragging (`tech.md` §3.1).
class GraphView extends StatefulWidget {
  const new({
    required this.controller,
    super.key,
    this.onNodeTap,
    this.onNodeLongPress,
    this.onBackgroundTap,
    this.fitPadding = const EdgeInsets.fromLTRB(40, 110, 40, 140),
  });

  final GraphController controller;
  final ValueChanged<int>? onNodeTap;
  final void Function(int node, Offset globalPosition)? onNodeLongPress;
  final VoidCallback? onBackgroundTap;

  /// Space kept free around the graph when fitting (bars overlay the canvas).
  final EdgeInsets fitPadding;

  @override
  State<GraphView> createState() => GraphViewState();
}

class GraphViewState extends State<GraphView>
    with SingleTickerProviderStateMixin {
  final _labels = LabelCache();
  Size _size = Size.zero;
  bool _fitted = false;

  int? _dragging;
  Offset _lastFocal = Offset.zero;
  double _lastScale = 1;

  GraphController get _c => widget.controller;

  late final AnimationController _focus =
      AnimationController(vsync: this, duration: Motion.focus)..addListener(() {
        widget.controller.focusProgress = Motion.emphasized.transform(
          _focus.value,
        );
      });
  int? _lastFocus;

  @override
  void initState() {
    super.initState();
    _lastFocus = widget.controller.focusedLine;
    widget.controller.addListener(_watchFocus);
  }

  void _watchFocus() {
    final f = widget.controller.focusedLine;
    if (f == _lastFocus) return;
    _lastFocus = f;
    if (f != null) _focus.forward(from: 0);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_watchFocus);
    _focus.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(GraphView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_watchFocus);
      widget.controller.addListener(_watchFocus);
      _lastFocus = widget.controller.focusedLine;
      _labels.clear();
      _fitted = false;
    }
  }

  /// Frames every node in view.
  void fit() {
    if (_size.isEmpty) return;
    final pad = widget.fitPadding;
    final inner = Size(
      _size.width - pad.horizontal,
      _size.height - pad.vertical,
    );
    _c.camera.fit(_c.index.bounds(), inner, padding: 0);
    _c.camera.panBy(Offset(pad.left, pad.top));
  }

  /// Centers the camera on a node.
  void centerOn(int node, {double? scale}) {
    final s = scale ?? _c.camera.scale;
    final target = _size.center(Offset.zero) - _c.nodeWorld(node) * s;
    _c.camera.set(target, s);
  }

  void _onScaleStart(ScaleStartDetails d) {
    _lastFocal = d.localFocalPoint;
    _lastScale = 1;
    if (d.pointerCount == 1) {
      final hit = _c.hitTest(d.localFocalPoint);
      if (hit != null) {
        _dragging = hit;
        _c.selected = hit;
      }
    }
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    final drag = _dragging;
    if (drag != null && d.pointerCount == 1) {
      _c.engine.pin(drag, _c.camera.toWorld(d.localFocalPoint));
      return;
    }
    if (d.scale != _lastScale) {
      _c.camera.zoomAt(d.localFocalPoint, d.scale / _lastScale);
      _lastScale = d.scale;
    }
    _c.camera.panBy(d.localFocalPoint - _lastFocal);
    _lastFocal = d.localFocalPoint;
  }

  void _onScaleEnd(ScaleEndDetails d) {
    final drag = _dragging;
    if (drag != null) _c.engine.unpin(drag);
    _dragging = null;
  }

  void _onTapUp(TapUpDetails d) {
    final hit = _c.hitTest(d.localPosition);
    if (hit == null) {
      _c.selected = null;
      widget.onBackgroundTap?.call();
    } else {
      _c.selected = hit;
      widget.onNodeTap?.call(hit);
    }
  }

  void _onLongPress(LongPressStartDetails d) {
    final hit = _c.hitTest(d.localPosition);
    if (hit == null) return;
    _c.selected = hit;
    widget.onNodeLongPress?.call(hit, d.globalPosition);
  }

  void _semanticTap(int node) {
    _c.selected = node;
    widget.onNodeTap?.call(node);
  }

  void _semanticLongPress(int node) {
    _c.selected = node;
    final box = context.findRenderObject() as RenderBox?;
    final local = _c.camera.toScreen(_c.nodeWorld(node));
    widget.onNodeLongPress?.call(node, box?.localToGlobal(local) ?? local);
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      final factor = event.scrollDelta.dy > 0 ? 0.9 : 1.1;
      _c.camera.zoomAt(event.localPosition, factor);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = GraphStyle(
      edge: t.textPrimary.withValues(alpha: 0.16),
      nodeFill: t.nodeFill,
      nodeStroke: t.textPrimary.withValues(alpha: 0.7),
      label: t.textSecondary,
      accent: t.accent,
      selection: t.textPrimary,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        if (!_fitted && !_size.isEmpty) {
          _fitted = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) fit();
          });
        }
        return Listener(
          onPointerSignal: _onPointerSignal,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: _onScaleStart,
            onScaleUpdate: _onScaleUpdate,
            onScaleEnd: _onScaleEnd,
            onTapUp: _onTapUp,
            onLongPressStart: _onLongPress,
            child: Semantics(
              label: 'Grafo com ${_c.scene.nodes.length} nodes',
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(painter: EdgesPainter(_c, style)),
                  ),
                  RepaintBoundary(
                    child: CustomPaint(painter: NodesPainter(_c, style)),
                  ),
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: LabelsPainter(_c, style, _labels),
                    ),
                  ),
                  GraphSemantics(
                    controller: _c,
                    onTap: _semanticTap,
                    onLongPress: _semanticLongPress,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
