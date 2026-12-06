import 'dart:math' as math;

import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/node_shapes.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:material_ui/material_ui.dart';

/// Note row: shape tile, title + subtitle, trailing meta (Carrossel list).
class NoteRow extends StatelessWidget {
  const new({
    required this.title,
    super.key,
    this.subtitle,
    this.trailing,
    this.shape = NodeShape.circle,
    this.color,
    this.onTap,
    this.onLongPress,
    this.divider = true,
  });

  final String title;
  final String? subtitle;
  final String? trailing;
  final NodeShape shape;
  final String? color;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: onTap != null,
      label: title,
      child: Pressable(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          decoration: divider
              ? BoxDecoration(
                  border: Border(bottom: BorderSide(color: t.borderSubtle)),
                )
              : null,
          child: Row(
            children: [
              IconTile(
                child: NodeShapeIcon(
                  shape: shape,
                  color: parseHexColor(color) ?? t.textSecondary,
                  size: 11,
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TypeScale.body.copyWith(
                        color: t.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TypeScale.caption.copyWith(
                            color: t.textTertiary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: Space.sm),
                Text(
                  trailing!,
                  style: TypeScale.caption.copyWith(color: t.textTertiary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Space card for the home carousel: graph preview, title, counts, Line dots.
class SpaceCard extends StatelessWidget {
  const new({
    required this.title,
    required this.subtitle,
    super.key,
    this.preview,
    this.seed = 0,
    this.accent,
    this.lineColors = const [],
    this.onTap,
    this.onLongPress,
    this.width = 270,
  });

  final String title;
  final String subtitle;

  /// Cached PNG of the Space graph (`tech.md` §4); a generated sketch is drawn
  /// while none exists.
  final ImageProvider? preview;
  final int seed;
  final Color? accent;
  final List<Color> lineColors;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = accent ?? t.accent;
    return SizedBox(
      width: width,
      child: MetalCard(
        radius: 20,
        onTap: onTap,
        onLongPress: onLongPress,
        semanticLabel: 'Espaço $title',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.md),
              child: Container(
                height: 150,
                decoration: BoxDecoration(
                  border: Border.all(color: t.borderSubtle),
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
                child: preview != null
                    ? Image(
                        image: preview!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        gaplessPlayback: true,
                      )
                    : CustomPaint(
                        size: Size.infinite,
                        painter: MiniGraphPainter(
                          seed: seed,
                          accent: color,
                          muted: t.textPrimary.withValues(alpha: 0.16),
                          fill: t.nodeFill,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: Space.md + 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TypeScale.titleM.copyWith(
                          fontSize: 20,
                          color: t.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TypeScale.caption.copyWith(
                          color: t.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (lineColors.isNotEmpty)
                  _StackedDots(
                    colors: lineColors.take(4).toList(),
                    ring: t.surface2,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StackedDots extends StatelessWidget {
  const new({required this.colors, required this.ring});

  final List<Color> colors;
  final Color ring;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 14.0 + (colors.length - 1) * 9,
      height: 14,
      child: Stack(
        children: [
          for (var i = 0; i < colors.length; i++)
            Positioned(
              left: i * 9.0,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors[i],
                  border: Border.all(color: ring, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Deterministic placeholder sketch of a graph, keyed by [seed].
class MiniGraphPainter extends CustomPainter {
  const new({
    required this.seed,
    required this.accent,
    required this.muted,
    required this.fill,
  });

  final int seed;
  final Color accent;
  final Color muted;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(seed);
    final points = [
      for (var i = 0; i < 8; i++)
        Offset(
          size.width * (0.12 + 0.76 * random.nextDouble()),
          size.height * (0.15 + 0.7 * random.nextDouble()),
        ),
    ]..sort((a, b) => a.dx.compareTo(b.dx));
    final edge = Paint()
      ..color = muted
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < points.length; i++) {
      final j = (i + 2 + random.nextInt(3)) % points.length;
      canvas.drawLine(points[i], points[j], edge);
    }
    final line = Paint()
      ..color = accent
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 3; i++) {
      canvas.drawLine(points[i], points[i + 1], line);
    }
    for (var i = 0; i < points.length; i++) {
      final onLine = i <= 3;
      final r = onLine ? 6.0 : 4.5;
      canvas
        ..drawCircle(points[i], r, Paint()..color = fill)
        ..drawCircle(
          points[i],
          r,
          Paint()
            ..color = onLine ? accent : muted.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = onLine ? 1.8 : 1.2,
        );
    }
  }

  @override
  bool shouldRepaint(MiniGraphPainter old) =>
      old.seed != seed || old.accent != accent || old.muted != muted;
}

/// Row for settings-like grouped lists.
class SettingRow extends StatelessWidget {
  const new({
    required this.label,
    super.key,
    this.trailing,
    this.onTap,
    this.divider = true,
  });

  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        decoration: divider
            ? BoxDecoration(
                border: Border(bottom: BorderSide(color: t.borderSubtle)),
              )
            : null,
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TypeScale.body.copyWith(color: t.textPrimary),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Empty state with a short message and optional action.
class EmptyState extends StatelessWidget {
  const new({
    required this.title,
    required this.message,
    super.key,
    this.action,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: Space.x3,
        horizontal: Space.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TypeScale.titleM.copyWith(color: t.textPrimary),
          ),
          const SizedBox(height: Space.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TypeScale.body.copyWith(color: t.textSecondary),
          ),
          if (action != null) ...[const SizedBox(height: Space.lg), action!],
        ],
      ),
    );
  }
}

/// Dot-and-title row used in chips lists and pickers.
class ColorLabel extends StatelessWidget {
  const new({required this.color, required this.label, super.key});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ColorDot(color: color, size: 8),
      const SizedBox(width: 6),
      Text(
        label,
        style: TypeScale.caption.copyWith(color: context.tokens.textPrimary),
      ),
    ],
  );
}
