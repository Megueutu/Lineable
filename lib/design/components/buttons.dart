import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:material_ui/material_ui.dart';

enum MetalButtonVariant { primary, secondary, ghost }

/// Buttons from `DESIGN.md` §5. Only one primary per screen.
class MetalButton extends StatelessWidget {
  const new({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.variant = MetalButtonVariant.primary,
    this.expand = false,
    this.height = 46,
  });

  const new secondary({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.expand = false,
    this.height = 44,
  }) : variant = MetalButtonVariant.secondary;

  const new ghost({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.expand = false,
    this.height = 44,
  }) : variant = MetalButtonVariant.ghost;

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final MetalButtonVariant variant;
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onPressed != null;
    final foreground = switch (variant) {
      MetalButtonVariant.primary => const Color(0xFF111214),
      MetalButtonVariant.secondary => t.textPrimary,
      MetalButtonVariant.ghost => t.textSecondary,
    };
    final decoration = switch (variant) {
      MetalButtonVariant.primary => BoxDecoration(
        gradient: t.metalButton,
        borderRadius: BorderRadius.circular(Radii.md),
        boxShadow: const [
          BoxShadow(
            color: Color(0x80000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      MetalButtonVariant.secondary => BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            t.textPrimary.withValues(alpha: 0.06),
            t.textPrimary.withValues(alpha: 0.01),
          ],
        ),
        border: Border.all(color: t.borderDefault),
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      MetalButtonVariant.ghost => BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.md),
      ),
    };
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: Space.sm),
        ],
        Text(
          label,
          style: TypeScale.label.copyWith(
            color: foreground,
            fontWeight: variant == MetalButtonVariant.primary
                ? FontWeight.w600
                : FontWeight.w500,
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Pressable(
          onTap: onPressed,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: Space.lg),
            decoration: decoration,
            child: content,
          ),
        ),
      ),
    );
  }
}

/// 44×44 icon button with tooltip/semantics.
class MetalIconButton extends StatelessWidget {
  const new({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
    this.filled = false,
    this.primary = false,
    this.size = 44,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Secondary-style background and border.
  final bool filled;

  /// Metal gradient (the screen's one primary action).
  final bool primary;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final decoration = primary
        ? BoxDecoration(
            gradient: t.metalButton,
            borderRadius: BorderRadius.circular(Radii.md + 1),
          )
        : filled
        ? BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                t.textPrimary.withValues(alpha: 0.06),
                t.textPrimary.withValues(alpha: 0.01),
              ],
            ),
            border: Border.all(color: t.borderDefault),
            borderRadius: BorderRadius.circular(Radii.md),
          )
        : null;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Pressable(
          onTap: onPressed,
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: decoration,
            child: Icon(
              icon,
              size: 18,
              color:
                  color ??
                  (primary ? const Color(0xFF111214) : t.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating "Criar" pill: glass with a metal square (`DESIGN.md`, Carrossel).
class CreatePill extends StatelessWidget {
  const new({
    required this.onPressed,
    super.key,
    this.label = 'Criar',
    this.icon,
  });

  final VoidCallback onPressed;
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        onTap: onPressed,
        child: GlassSurface(
          padding: const EdgeInsets.fromLTRB(7, 7, 22, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: t.metalButton,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon ?? Icons.add_rounded,
                  size: 20,
                  color: const Color(0xFF111214),
                ),
              ),
              const SizedBox(width: Space.md),
              Text(
                label,
                style: TypeScale.label.copyWith(
                  fontWeight: FontWeight.w600,
                  color: t.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
