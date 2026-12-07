import 'dart:typed_data';

import 'package:lineable/domain/models.dart';
import 'package:lineable/features/graph/camera.dart';
import 'package:lineable/features/graph/layout_engine.dart';
import 'package:lineable/features/graph/spatial_index.dart';
import 'package:material_ui/material_ui.dart';

/// A node as drawn: resolved shape and color, index-addressed.
@immutable
class SceneNode {
  const new({
    required this.key,
    required this.title,
    required this.kind,
    required this.shape,
    this.color,
  });

  /// Stable id (note id or folder path).
  final String key;
  final String title;
  final NodeKind kind;
  final NodeShape shape;
  final Color? color;
}

/// A Line drawn over the graph: ordered node indices and a color.
@immutable
class SceneLine {
  const new({required this.key, required this.color, required this.nodes});

  final String key;
  final Color color;
  final List<int> nodes;
}

/// Immutable description of what to draw; positions come from the engine.
@immutable
class GraphScene {
  new({required this.nodes, required this.edges, this.lines = const []})
    : indexOf = {for (var i = 0; i < nodes.length; i++) nodes[i].key: i};

  final List<SceneNode> nodes;

  /// Pairs of node indices.
  final Int32List edges;
  final List<SceneLine> lines;
  final Map<String, int> indexOf;

  /// Lines passing through each node (for ring segments).
  late final List<List<Color>> ringColors = () {
    final out = List.generate(nodes.length, (_) => <Color>[]);
    for (final line in lines) {
      for (final i in line.nodes.toSet()) {
        out[i].add(line.color);
      }
    }
    return out;
  }();
}

/// Everything the painters need, plus interaction state. Painters listen to
/// it; it re-notifies when the camera moves, a layout frame arrives, or
/// selection/focus change.
class GraphController extends ChangeNotifier {
  new({required this._scene, required this.engine, GraphCamera? camera})
    : camera = camera ?? GraphCamera() {
    this.camera.addListener(notifyListeners);
    engine.addListener(_onFrame);
  }

  GraphScene _scene;
  final LayoutEngine engine;

  GraphScene get scene => _scene;

  /// Restyles in place (titles, colors, Lines) when nodes and edges are
  /// unchanged, so camera, selection and focus survive index updates.
  void updateScene(GraphScene next) {
    assert(next.nodes.length == _scene.nodes.length, 'same structure only');
    _scene = next;
    final f = _focusedLine;
    if (f != null && f >= next.lines.length) _focusedLine = null;
    notifyListeners();
  }

  final GraphCamera camera;

  int? _selected;
  int? _focusedLine;
  SpatialIndex? _index;
  Float32List? _indexed;

  Float32List get positions => engine.positions;

  int? get selected => _selected;
  set selected(int? value) {
    if (value == _selected) return;
    _selected = value;
    notifyListeners();
  }

  double _focusProgress = 1;

  /// 0→1 while entering focus (`DESIGN.md` §7 `focus`, driven by the view).
  double get focusProgress => _focusProgress;
  set focusProgress(double value) {
    if (value == _focusProgress) return;
    _focusProgress = value;
    notifyListeners();
  }

  /// Index in [GraphScene.lines] of the Line in focus (`spec.md` §5.2).
  int? get focusedLine => _focusedLine;
  set focusedLine(int? value) {
    if (value == _focusedLine) return;
    _focusedLine = value;
    notifyListeners();
  }

  /// Spatial index of the current frame (rebuilt lazily once per frame).
  SpatialIndex get index {
    final p = positions;
    if (_index == null || !identical(_indexed, p)) {
      _index = SpatialIndex(p);
      _indexed = p;
    }
    return _index!;
  }

  void _onFrame() {
    _index = null;
    notifyListeners();
  }

  Offset nodeWorld(int i) => Offset(positions[i * 2], positions[i * 2 + 1]);

  /// Node under a screen point (touch slop scales with zoom), or null.
  int? hitTest(Offset screen) {
    final world = camera.toWorld(screen);
    final hit = index.nearest(world, 22 / camera.scale);
    return hit < 0 ? null : hit;
  }

  @override
  void dispose() {
    camera.removeListener(notifyListeners);
    engine.removeListener(_onFrame);
    super.dispose();
  }
}
