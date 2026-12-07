import 'package:lineable/design/components/app_background.dart';
import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Screen scaffold: background + safe area + optional floating overlay.
class LineableScaffold extends StatelessWidget {
  const new({
    required this.body,
    super.key,
    this.floating,
    this.background,
    this.resizeToAvoidBottomInset = false,
  });

  final Widget body;

  /// Bottom-centered floating control (Criar pill, docks).
  final Widget? floating;

  /// Replaces the default background (graph canvas, banners).
  final Widget? background;

  /// Shrinks the body above the keyboard (editors).
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: AppBackground(
        child: _SharedBackdrop(
          child: Stack(
            children: [
              ?background,
              SafeArea(bottom: false, child: body),
              if (floating != null)
                Positioned(
                  left: Space.md,
                  right: Space.md,
                  bottom: MediaQuery.paddingOf(context).bottom + Space.xxl,
                  child: Center(child: floating),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One shared backdrop layer for every glass panel on the screen: blurring
/// once instead of per panel keeps the graph screens smooth.
class _SharedBackdrop extends StatefulWidget {
  const new({required this.child});

  final Widget child;

  @override
  State<_SharedBackdrop> createState() => _SharedBackdropState();
}

class _SharedBackdropState extends State<_SharedBackdrop> {
  final _key = BackdropKey();

  @override
  Widget build(BuildContext context) =>
      BackdropGroup(backdropKey: _key, child: widget.child);
}

/// Overline section header with an optional trailing action.
class SectionHeader extends StatelessWidget {
  const new(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title.toUpperCase(),
            style: TypeScale.overline.copyWith(
              color: context.tokens.textSecondary,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Breadcrumb: `Espaços › Viagem 2026 › China`.
class Breadcrumb extends StatelessWidget {
  const new({required this.parts, super.key, this.onTap});

  final List<String> parts;

  /// Called with the index of a tapped segment.
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final children = <InlineSpan>[];
    for (var i = 0; i < parts.length; i++) {
      if (i > 0) {
        children.add(
          TextSpan(
            text: '  ›  ',
            style: TextStyle(color: t.textTertiary),
          ),
        );
      }
      children.add(TextSpan(text: parts[i]));
    }
    return Text.rich(
      TextSpan(children: children),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TypeScale.caption.copyWith(color: t.textSecondary),
    );
  }
}

/// Glass top bar used by the Space screen and other overlays.
class GlassTopBar extends StatelessWidget {
  const new({
    required this.title,
    super.key,
    this.subtitle,
    this.onBack,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return GlassSurface(
      bar: true,
      radius: Radii.lg,
      shadow: false,
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
      child: Row(
        children: [
          if (onBack != null)
            MetalIconButton(
              icon: LucideIcons.chevronLeft,
              tooltip: 'Voltar',
              onPressed: onBack,
            ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TypeScale.caption.copyWith(
                      color: t.textTertiary,
                      fontSize: 11,
                    ),
                  ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TypeScale.titleM.copyWith(color: t.textPrimary),
                ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Search input from `DESIGN.md` (surface2, 44 high, md radius).
class SearchField extends StatelessWidget {
  const new({
    required this.controller,
    super.key,
    this.hint = 'Buscar notas, tags, propriedades',
    this.onChanged,
    this.autofocus = false,
    this.trailing,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: Space.md + 2),
      decoration: BoxDecoration(
        color: t.surface2,
        border: Border.all(color: t.borderDefault),
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.search, size: 16, color: t.textTertiary),
          const SizedBox(width: Space.sm + 2),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: autofocus,
              onChanged: onChanged,
              cursorColor: t.textPrimary,
              style: TypeScale.body.copyWith(color: t.textPrimary),
              decoration: InputDecoration.collapsed(
                hintText: hint,
                hintStyle: TypeScale.body.copyWith(color: t.textTertiary),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Two/three-option segmented control with a raised selected segment.
class MetalSegmented<T> extends StatelessWidget {
  const new({
    required this.values,
    required this.selected,
    required this.onChanged,
    super.key,
    this.labelOf,
    this.iconOf,
    this.tooltipOf,
  });

  final List<T> values;
  final T selected;
  final ValueChanged<T> onChanged;
  final String Function(T value)? labelOf;
  final IconData Function(T value)? iconOf;
  final String Function(T value)? tooltipOf;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: t.surface1,
        border: Border.all(color: t.borderDefault),
        borderRadius: BorderRadius.circular(Radii.md - 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final value in values)
            Semantics(
              button: true,
              selected: value == selected,
              label: tooltipOf?.call(value) ?? labelOf?.call(value),
              child: Pressable(
                onTap: () => onChanged(value),
                child: AnimatedContainer(
                  duration: Motion.fast,
                  height: 30,
                  padding: EdgeInsets.symmetric(
                    horizontal: labelOf == null ? 9 : 12,
                  ),
                  alignment: Alignment.center,
                  decoration: value == selected
                      ? BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [t.surface3, t.surface2],
                          ),
                          borderRadius: BorderRadius.circular(Radii.sm),
                          boxShadow: [
                            BoxShadow(
                              color: t.textPrimary.withValues(alpha: 0.08),
                              offset: const Offset(0, -0.5),
                            ),
                          ],
                        )
                      : null,
                  child: labelOf != null
                      ? Text(
                          labelOf!(value),
                          style: TypeScale.caption.copyWith(
                            fontWeight: FontWeight.w500,
                            color: value == selected
                                ? t.textPrimary
                                : t.textSecondary,
                          ),
                        )
                      : Icon(
                          iconOf!(value),
                          size: 16,
                          color: value == selected
                              ? t.textPrimary
                              : t.textSecondary,
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Metal switch (`DESIGN.md` Ajustes).
class MetalSwitch extends StatelessWidget {
  const new({
    required this.value,
    required this.onChanged,
    required this.label,
    super.key,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      toggled: value,
      label: label,
      child: Pressable(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: Motion.fast,
          width: 46,
          height: 28,
          padding: const EdgeInsets.all(3),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            gradient: value ? t.metalBadge : null,
            color: value ? null : t.surface3,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: value ? const Color(0xFF111214) : null,
              gradient: value
                  ? null
                  : const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFFFFF), Color(0xFFC9CBD0)],
                    ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x80000000),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens a glass bottom sheet (`DESIGN.md` §5, spring motion).
Future<T?> showGlassSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99050506),
    // `sheet` motion: quick rise with a soft settle.
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 320),
      reverseDuration: Duration(milliseconds: 220),
      curve: Cubic(0.2, 0.9, 0.3, 1.04),
    ),
    builder: (context) => Padding(
      padding: EdgeInsets.only(
        left: Space.sm,
        right: Space.sm,
        bottom: MediaQuery.viewInsetsOf(context).bottom + Space.sm,
      ),
      child: GlassSurface(
        radius: 30,
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(bottom: Space.lg),
                decoration: BoxDecoration(
                  color: context.tokens.textPrimary.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            Builder(builder: builder),
          ],
        ),
      ),
    ),
  );
}
