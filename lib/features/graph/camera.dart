import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Graph camera: world → screen is `screen = world * scale + offset`.
/// Owns no widgets; painters listen to it to repaint without rebuilds.
class GraphCamera extends ChangeNotifier {
  new({this.minScale = 0.05, this.maxScale = 4});

  final double minScale;
  final double maxScale;

  Offset _offset = Offset.zero;
  double _scale = 1;

  Offset get offset => _offset;
  double get scale => _scale;

  Offset toScreen(Offset world) => world * _scale + _offset;
  Offset toWorld(Offset screen) => (screen - _offset) / _scale;

  /// Visible world rectangle for a viewport [size].
  Rect visibleWorld(Size size) => Rect.fromPoints(
    toWorld(Offset.zero),
    toWorld(size.bottomRight(Offset.zero)),
  );

  void panBy(Offset delta) {
    if (delta == Offset.zero) return;
    _offset += delta;
    notifyListeners();
  }

  /// Zooms by [factor] keeping [focal] (screen point) fixed.
  void zoomAt(Offset focal, double factor) {
    final next = (_scale * factor).clamp(minScale, maxScale);
    if (next == _scale) return;
    final world = toWorld(focal);
    _scale = next;
    _offset = focal - world * _scale;
    notifyListeners();
  }

  void set(Offset offset, double scale) {
    _offset = offset;
    _scale = scale.clamp(minScale, maxScale);
    notifyListeners();
  }

  /// Fits [bounds] (world) into [size] with [padding] (screen px).
  void fit(Rect bounds, Size size, {double padding = 48}) {
    if (bounds.isEmpty && bounds.width == 0 && bounds.height == 0) {
      set(size.center(Offset.zero) - bounds.center, 1);
      return;
    }
    final sx = (size.width - padding * 2) / math.max(bounds.width, 1);
    final sy = (size.height - padding * 2) / math.max(bounds.height, 1);
    final s = math.min(math.min(sx, sy), 1.6).clamp(minScale, maxScale);
    set(size.center(Offset.zero) - bounds.center * s, s);
  }
}
