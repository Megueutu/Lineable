import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:lineable/domain/models.dart';
import 'package:lineable/features/graph/force_simulation.dart';
import 'package:lineable/features/graph/static_layouts.dart';
import 'package:material_ui/material_ui.dart';

/// Produces node positions for a graph and publishes them as a
/// [Listenable]: painters repaint on each new frame, widgets never rebuild.
abstract class LayoutEngine extends ChangeNotifier {
  /// Flat `[x0, y0, …]` world positions of the latest frame.
  Float32List get positions;

  /// Whether the layout is still moving.
  bool get running;

  void pin(int node, Offset world);
  void unpin(int node);

  /// Restarts the layout (e.g. "reorganizar").
  void reheat();

  @override
  void dispose();
}

/// Messages to the layout worker.
sealed class _Command {
  const new();
}

final class _Pin extends _Command {
  const new(this.node, this.x, this.y);
  final int node;
  final double x;
  final double y;
}

final class _Unpin extends _Command {
  const new(this.node);
  final int node;
}

final class _Reheat extends _Command {
  const new();
}

/// Shared stepping logic for both engines.
class _Stepper {
  new(int count, Int32List edges, Float32List? warm, this.layout)
    : _sim = layout == GraphLayout.force
          ? ForceSimulation(nodeCount: count, edges: edges, positions: warm)
          : null,
      _static = switch (layout) {
        GraphLayout.force => null,
        GraphLayout.tree => StaticLayouts.tree(count, edges),
        GraphLayout.radial => StaticLayouts.radial(count, edges),
      } {
    // A warm start is already arranged: begin cool so it only adjusts.
    if (warm != null) _sim?.alpha = 0.12;
  }

  final GraphLayout layout;
  final ForceSimulation? _sim;
  final Float32List? _static;

  Float32List get positions => _sim?.positions ?? _static!;
  bool get running => _sim != null && !_sim.settled;

  /// Advances one frame. Large graphs take one tick per frame; small ones a
  /// few, so they settle quickly.
  void step() {
    final sim = _sim;
    if (sim == null) return;
    final ticks = sim.nodeCount < 300 ? 3 : 1;
    for (var i = 0; i < ticks && !sim.settled; i++) {
      sim.tick();
    }
  }

  void apply(_Command command) {
    switch (command) {
      case _Pin(:final node, :final x, :final y):
        if (_sim != null) {
          _sim
            ..pin(node, x, y)
            ..alphaTarget = 0.3
            ..reheat();
        } else {
          _static![node * 2] = x;
          _static[node * 2 + 1] = y;
        }
      case _Unpin(:final node):
        _sim
          ?..unpin(node)
          ..alphaTarget = 0;
      case _Reheat():
        _sim?.alpha = 1;
    }
  }
}

/// Runs the layout on the current isolate with a timer (widget tests,
/// tiny graphs).
class LocalLayoutEngine extends LayoutEngine {
  new({
    required int nodeCount,
    required Int32List edges,
    required GraphLayout layout,
    Float32List? warm,
  }) : _stepper = _Stepper(nodeCount, edges, warm, layout) {
    _schedule();
  }

  final _Stepper _stepper;
  Timer? _timer;

  @override
  Float32List get positions => _stepper.positions;

  @override
  bool get running => _stepper.running;

  void _schedule() {
    if (_timer != null || !_stepper.running) return;
    _timer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      _stepper.step();
      notifyListeners();
      if (!_stepper.running) {
        _timer?.cancel();
        _timer = null;
      }
    });
  }

  void _send(_Command command) {
    _stepper.apply(command);
    notifyListeners();
    _schedule();
  }

  @override
  void pin(int node, Offset world) => _send(_Pin(node, world.dx, world.dy));

  @override
  void unpin(int node) => _send(_Unpin(node));

  @override
  void reheat() => _send(const _Reheat());

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// Runs the layout in a long-lived isolate (`tech.md` §3.3). Frames come
/// back as [TransferableTypedData] (no copy), at most one per 16 ms.
class IsolateLayoutEngine extends LayoutEngine {
  new _(this._positions);

  static Future<IsolateLayoutEngine> start({
    required int nodeCount,
    required Int32List edges,
    required GraphLayout layout,
    Float32List? warm,
  }) async {
    final initial = warm ?? ForceSimulation.phyllotaxis(nodeCount);
    final engine = IsolateLayoutEngine._(Float32List.fromList(initial));
    final inbox = ReceivePort();
    engine._inbox = inbox;
    final ready = Completer<SendPort>();
    inbox.listen((message) {
      switch (message) {
        case final SendPort port:
          ready.complete(port);
        case (final TransferableTypedData frame, final bool running):
          engine
            .._positions = frame.materialize().asFloat32List()
            .._running = running
            ..notifyListeners();
      }
    });
    engine._isolate = await Isolate.spawn(_worker, (
      inbox.sendPort,
      nodeCount,
      TransferableTypedData.fromList([edges]),
      warm == null ? null : TransferableTypedData.fromList([warm]),
      layout,
    ), debugName: 'graph-layout');
    return engine.._port = await ready.future;
  }

  Float32List _positions;
  bool _running = true;
  Isolate? _isolate;
  ReceivePort? _inbox;
  SendPort? _port;

  @override
  Float32List get positions => _positions;

  @override
  bool get running => _running;

  @override
  void pin(int node, Offset world) {
    // Move locally right away so dragging feels instant.
    _positions[node * 2] = world.dx;
    _positions[node * 2 + 1] = world.dy;
    notifyListeners();
    _port?.send(_Pin(node, world.dx, world.dy));
  }

  @override
  void unpin(int node) => _port?.send(_Unpin(node));

  @override
  void reheat() => _port?.send(const _Reheat());

  @override
  void dispose() {
    _isolate?.kill(priority: Isolate.immediate);
    _inbox?.close();
    super.dispose();
  }

  static void _worker(
    (SendPort, int, TransferableTypedData, TransferableTypedData?, GraphLayout)
    args,
  ) {
    final (out, count, edgeData, warmData, layout) = args;
    final stepper = _Stepper(
      count,
      edgeData.materialize().asInt32List(),
      warmData?.materialize().asFloat32List(),
      layout,
    );
    final commands = ReceivePort();
    out.send(commands.sendPort);
    void emit() => out.send((
      TransferableTypedData.fromList([Float32List.fromList(stepper.positions)]),
      stepper.running,
    ));

    Timer? timer;
    void schedule() {
      if (timer != null || !stepper.running) return;
      timer = Timer.periodic(const Duration(milliseconds: 16), (_) {
        stepper.step();
        emit();
        if (!stepper.running) {
          timer?.cancel();
          timer = null;
        }
      });
    }

    commands.listen((message) {
      if (message is _Command) {
        stepper.apply(message);
        schedule();
      }
    });
    emit();
    schedule();
  }
}
