import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:material_ui/material_ui.dart';

/// Pill chip with an optional leading widget.
class MetalChip extends StatelessWidget {
  const new({
    required this.label,
    super.key,
    this.leading,
    this.selected = false,
    this.onTap,
    this.height = 32,
    this.tint,
  });

  final String label;
  final Widget? leading;
  final bool selected;
  final VoidCallback? onTap;
  final double height;

  /// Colors the chip (e.g. a Line chip in focus).
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final background = tint != null
        ? tint!.withValues(alpha: 0.12)
        : selected
        ? t.surface3
        : t.surface2;
    final border = tint != null
        ? tint!.withValues(alpha: 0.35)
        : selected
        ? t.textPrimary.withValues(alpha: 0.14)
        : t.borderDefault;
    final chip = Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: Space.md),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 6)],
          Text(
            label,
            style: TypeScale.label.copyWith(
              color: tint ?? (selected ? t.textPrimary : t.textSecondary),
              fontSize: height < 30 ? 12 : 13,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return chip;
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(onTap: onTap, child: chip),
    );
  }
}

/// Colored dot (Line colors, accents).
class ColorDot extends StatelessWidget {
  const new({
    required this.color,
    super.key,
    this.size = 9,
    this.glow = false,
    this.hollow = false,
  });

  final Color color;
  final double size;
  final bool glow;
  final bool hollow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hollow ? null : color,
        border: hollow ? Border.all(color: color, width: 1.6) : null,
        boxShadow: glow ? [BoxShadow(color: color, blurRadius: 10)] : null,
      ),
    );
  }
}

/// Chip for a Line: colored dot + title.
class LineChip extends StatelessWidget {
  const new({
    required this.title,
    required this.color,
    super.key,
    this.onTap,
    this.focused = false,
  });

  final String title;
  final String? color;
  final VoidCallback? onTap;
  final bool focused;

  @override
  Widget build(BuildContext context) {
    final c = parseHexColor(color) ?? context.tokens.accent;
    return MetalChip(
      label: title,
      height: 36,
      onTap: onTap,
      tint: focused ? c : null,
      leading: ColorDot(color: c, glow: focused),
    );
  }
}

/// Single-selection row of chips (filters).
class ChoiceChips<T> extends StatelessWidget {
  const new({
    required this.values,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<T> values;
  final String Function(T value) labelOf;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final value in values)
          MetalChip(
            label: labelOf(value),
            selected: value == selected,
            onTap: () => onSelected(value),
          ),
      ],
    );
  }
}
