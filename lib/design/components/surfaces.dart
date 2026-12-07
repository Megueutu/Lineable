import 'dart:ui' show ImageFilter;

import 'package:lineable/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// 1px metallic gradient border around [child] (`DESIGN.md` §5, "Cartão").
///
/// Implemented as an outer gradient box with an inner box inset by the
/// border width, which is cheaper than a gradient stroke.
class MetalEdge extends StatelessWidget {
  const new({
    required this.child,
    super.key,
    this.radius = Radii.lg,
    this.strong = false,
    this.fill,
    this.padding = EdgeInsets.zero,
    this.edge,
  });

  final Widget child;
  final double radius;

  /// Uses `metal.edge.strong` (floating surfaces).
  final bool strong;

  /// Inner fill; defaults to the card gradient.
  final Decoration? fill;
  final EdgeInsetsGeometry padding;

  /// Overrides the edge gradient (e.g. tinted with a Line color).
  final Gradient? edge;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: edge ?? (strong ? t.metalEdgeStrong : t.metalEdge),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(1),
        child: DecoratedBox(
          decoration:
              fill ??
              BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [t.surface2, t.surface1],
                ),
                borderRadius: BorderRadius.circular(radius - 1),
              ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Card: [MetalEdge] with the card fill and an optional tap target.
class MetalCard extends StatelessWidget {
  const new({
    required this.child,
    super.key,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(Space.lg),
    this.radius = Radii.lg,
    this.edge,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Gradient? edge;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final card = MetalEdge(
      radius: radius,
      padding: padding,
      edge: edge,
      child: child,
    );
    if (onTap == null && onLongPress == null) return card;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: _Pressable(onTap: onTap, onLongPress: onLongPress, child: card),
    );
  }
}

/// Floating glass surface: blur + translucent fill + strong metal edge +
/// shadow. Falls back to a solid fill with "reduce transparency".
class GlassSurface extends StatelessWidget {
  const new({
    required this.child,
    super.key,
    this.radius = Radii.xl,
    this.padding = EdgeInsets.zero,
    this.shadow = true,
    this.bar = false,
    this.edge,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool shadow;

  /// Tints the metal edge (e.g. with a Line color).
  final Gradient? edge;

  /// Uses the lighter top-bar fill.
  final bool bar;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final solid = t.reduceTransparency;
    final fill = solid ? t.surface2 : (bar ? t.glassBar : t.glassFill);
    Widget content = MetalEdge(
      radius: radius,
      strong: true,
      edge: edge,
      padding: padding,
      fill: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radius - 1),
      ),
      child: child,
    );
    if (!solid) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropGroup.of(context) == null
            ? BackdropFilter(filter: _blur, child: content)
            : BackdropFilter.grouped(filter: _blur, child: content),
      );
    }
    if (!shadow) return content;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            // A dark-theme strength shadow reads as a slab on light.
            color: Theme.of(context).brightness == Brightness.light
                ? const Color(0x1F000000)
                : const Color(0x99000000),
            blurRadius: 44,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: content,
    );
  }
}

/// Square badge filled with the metal gradient (app icon, folder icons).
class MetalBadge extends StatelessWidget {
  const new({
    required this.child,
    super.key,
    this.size = 28,
    this.radius = Radii.sm,
  });

  final Widget child;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: context.tokens.metalBadge,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Small bordered square used as an icon holder in rows.
class IconTile extends StatelessWidget {
  const new({required this.child, super.key, this.size = 34});

  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: t.surface2,
        border: Border.all(color: t.borderDefault),
        borderRadius: BorderRadius.circular(Radii.sm + 2),
      ),
      child: child,
    );
  }
}

/// Press feedback from `DESIGN.md` §7: scale 0.98.
class _Pressable extends StatefulWidget {
  const new({required this.child, this.onTap, this.onLongPress});

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _down ? 0.98 : 1,
        duration: Motion.fast,
        curve: Motion.standard,
        child: widget.child,
      ),
    );
  }
}

/// Public pressable wrapper for custom tappable widgets.
class Pressable extends StatelessWidget {
  const new({required this.child, super.key, this.onTap, this.onLongPress});

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) =>
      _Pressable(onTap: onTap, onLongPress: onLongPress, child: child);
}

final _blur = ImageFilter.blur(sigmaX: Glass.blur, sigmaY: Glass.blur);
