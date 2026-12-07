import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/data/vault_service.dart';
import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/components/rows.dart';
import 'package:lineable/domain/codecs.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/graph/force_simulation.dart';
import 'package:lineable/features/graph/graph_scene.dart';
import 'package:lineable/features/graph/graph_view.dart';
import 'package:lineable/features/graph/layout_engine.dart';
import 'package:lineable/features/space/space_previews.dart';
import 'package:material_ui/material_ui.dart';

/// Graph data of a Space, live from the index.
final StreamProviderFamily<GraphData?, String> spaceGraphProvider =
    StreamProvider.family<GraphData?, String>((ref, path) async* {
      final service = await ref.watch(vaultServiceProvider.future);
      yield* service.queries.watchGraph(path);
    });

typedef EngineFactory = Future<LayoutEngine> Function({
  required int nodeCount,
  required Int32List edges,
  required GraphLayout layout,
  Float32List? warm,
});

/// Small graphs run locally (spawning an isolate costs more than they do);
/// larger ones get a dedicated isolate. Tests override with local engines.
final engineFactoryProvider = Provider<EngineFactory>(
  (ref) => ({required nodeCount, required edges, required layout, warm}) async {
    if (nodeCount < 80) {
      return LocalLayoutEngine(
        nodeCount: nodeCount,
        edges: edges,
        layout: layout,
        warm: warm,
      );
    }
    return await IsolateLayoutEngine.start(
      nodeCount: nodeCount,
      edges: edges,
      layout: layout,
      warm: warm,
    );
  },
);

/// Converts index data into a drawable scene (shapes resolved in 3 levels:
/// node, Space default per kind, app default — `spec.md` §3.7).
GraphScene buildScene(GraphData data) {
  final index = {
    for (var i = 0; i < data.nodes.length; i++) data.nodes[i].key: i,
  };
  final edges = <int>[];
  for (final e in data.edges) {
    final a = index[e.from];
    final b = index[e.to];
    if (a != null && b != null && a != b) edges.addAll([a, b]);
  }
  return GraphScene(
    nodes: [
      for (final n in data.nodes)
        SceneNode(
          key: n.key,
          title: n.title,
          kind: n.kind,
          shape: resolveShape(
            kind: n.kind,
            own: n.shape,
            spaceDefaults: data.space.shapes,
          ),
          color: parseHexColor(n.color),
        ),
    ],
    edges: Int32List.fromList(edges),
    lines: [
      for (final l in data.lines)
        SceneLine(
          key: l.def.id,
          color: parseHexColor(l.def.color) ?? const Color(0xFFC9CBD0),
          nodes: [for (final id in l.nodeIds) ?index[id]],
        ),
    ],
  );
}

/// The live graph of a Space. Rebuilds the layout engine only when the
/// structure (nodes, edges, layout) changes; restyles in place otherwise.
/// Positions are cached in the index for a warm start next time.
class SpaceGraph extends ConsumerStatefulWidget {
  const new({
    required this.path,
    super.key,
    this.onNodeTap,
    this.onNodeLongPress,
    this.onBackgroundTap,
    this.onController,
  });

  final String path;
  final void Function(GraphNode node)? onNodeTap;
  final void Function(GraphNode node, Offset global)? onNodeLongPress;
  final VoidCallback? onBackgroundTap;

  /// Exposes the current controller (Line focus, previews, recentering).
  final ValueChanged<GraphController?>? onController;

  @override
  ConsumerState<SpaceGraph> createState() => SpaceGraphState();
}

class SpaceGraphState extends ConsumerState<SpaceGraph> {
  final viewKey = GlobalKey<GraphViewState>();
  GraphController? _controller;
  GraphData? _data;
  String? _structure;
  int _generation = 0;
  bool _wasRunning = false;

  // Captured while mounted: `ref` is unusable in dispose().
  VaultService? _service;
  SpacePreviews? _previews;

  GraphController? get controller => _controller;
  GraphData? get data => _data;

  @override
  void initState() {
    super.initState();
    _previews = ref.read(spacePreviewsProvider).value;
    ref.listenManual(spaceGraphProvider(widget.path), (_, next) {
      final data = next.value;
      if (data != null) unawaited(_onData(data));
    }, fireImmediately: true);
  }

  static String _signature(GraphData d) => [
    d.space.layout.key,
    for (final n in d.nodes) n.key,
    '|',
    for (final e in d.edges) '${e.from}>${e.to}',
  ].join(',');

  Future<void> _onData(GraphData data) async {
    final structure = _signature(data);
    final scene = buildScene(data);
    final old = _controller;
    if (old != null && structure == _structure) {
      // Same nodes and edges: keep the engine and camera, restyle.
      final selected = old.selected;
      final focused = old.focusedLine;
      final next =
          GraphController(scene: scene, engine: old.engine, camera: old.camera)
            ..selected = selected
            ..focusedLine = focused != null && focused < scene.lines.length
                ? focused
                : null;
      _swap(next, data, disposeEngine: false);
      return;
    }
    final generation = ++_generation;
    final service = await ref.read(vaultServiceProvider.future);
    _service = service;
    _previews ??= ref.read(spacePreviewsProvider).value;
    final warm = await _warmStart(data, service.queries);
    final engine = await ref.read(engineFactoryProvider)(
      nodeCount: scene.nodes.length,
      edges: scene.edges,
      layout: data.space.layout,
      warm: warm,
    );
    if (!mounted || generation != _generation) {
      engine.dispose();
      return;
    }
    _structure = structure;
    _swap(
      GraphController(scene: scene, engine: engine, camera: old?.camera),
      data,
      disposeEngine: true,
    );
  }

  /// Previous on-screen positions win, then cached ones; if fewer than 80%
  /// of the nodes are known the layout starts fresh.
  Future<Float32List?> _warmStart(GraphData data, IndexQueries queries) async {
    final known = <String, (double, double)>{
      ...await queries.positions(widget.path),
      ...?_currentPositions(),
    };
    final n = data.nodes.length;
    if (n == 0) return null;
    final hits = data.nodes.where((node) => known.containsKey(node.key)).length;
    if (hits < n * 0.8) return null;
    final out = ForceSimulation.phyllotaxis(n);
    for (var i = 0; i < n; i++) {
      if (known[data.nodes[i].key] case (final x, final y)) {
        out[i * 2] = x;
        out[i * 2 + 1] = y;
      }
    }
    return out;
  }

  Map<String, (double, double)>? _currentPositions() {
    final c = _controller;
    if (c == null) return null;
    final p = c.positions;
    return {
      for (var i = 0; i < c.scene.nodes.length; i++)
        c.scene.nodes[i].key: (p[i * 2], p[i * 2 + 1]),
    };
  }

  void _swap(
    GraphController next,
    GraphData data, {
    required bool disposeEngine,
  }) {
    final old = _controller;
    old?.engine.removeListener(_onFrame);
    next.engine.addListener(_onFrame);
    setState(() {
      _controller = next;
      _data = data;
    });
    widget.onController?.call(next);
    if (old != null) {
      if (disposeEngine) {
        unawaited(_savePositions(old));
        old.engine.dispose();
      }
      old.dispose();
    }
  }

  void _onFrame() {
    final c = _controller;
    if (c == null) return;
    final running = c.engine.running;
    if (_wasRunning && !running) unawaited(_savePositions(c));
    _wasRunning = running;
  }

  Future<void> _savePositions(GraphController c) async {
    final positions = {
      for (var i = 0; i < c.scene.nodes.length; i++)
        c.scene.nodes[i].key: (c.positions[i * 2], c.positions[i * 2 + 1]),
    };
    await _service?.queries.savePositions(widget.path, positions);
  }

  @override
  void dispose() {
    final c = _controller;
    if (c != null) {
      final previews = _previews;
      if (previews != null) unawaited(previews.save(widget.path, c));
      unawaited(_savePositions(c));
      c.engine
        ..removeListener(_onFrame)
        ..dispose();
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final data = _data;
    if (c == null || data == null) return const SizedBox.expand();
    if (data.nodes.isEmpty) {
      return const Center(
        child: EmptyState(
          title: 'Espaço vazio',
          message: 'Crie a primeira nota com o botão +.',
        ),
      );
    }
    return GraphView(
      key: viewKey,
      controller: c,
      onNodeTap: (i) => widget.onNodeTap?.call(data.nodes[i]),
      onNodeLongPress: (i, global) =>
          widget.onNodeLongPress?.call(data.nodes[i], global),
      onBackgroundTap: widget.onBackgroundTap,
    );
  }
}

/// Note id → path helper for graph nodes.
String? notePathOf(GraphNode node) =>
    node.kind == NodeKind.note || node.kind == NodeKind.reference
    ? node.path
    : null;

/// Whether a graph node is a folder (Sub-espaço or Pasta).
bool isFolderNode(GraphNode node) =>
    node.kind == NodeKind.subspace || node.kind == NodeKind.static;

/// Id of a note node (its file stem).
String noteIdOf(GraphNode node) => idOfNotePath(node.path);
