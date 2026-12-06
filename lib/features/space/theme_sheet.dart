import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Background tints offered for a Space (dark-friendly hues).
const spaceBackgrounds = [
  '#1E3A5F',
  '#3B2A5C',
  '#4A2234',
  '#1F4A3A',
  '#4A3A1F',
];

/// Edits a folder's own `theme:` (not the inherited one). Pops with the new
/// YAML map; an empty map means "inherit everything".
Future<Map<String, Object?>?> showThemeSheet(
  BuildContext context, {
  required SpaceTheme own,
  required bool isSubspace,
}) {
  return showGlassSheet<Map<String, Object?>>(
    context,
    builder: (context) => _ThemeSheet(own: own, isSubspace: isSubspace),
  );
}

class _ThemeSheet extends StatefulWidget {
  const new({required this.own, required this.isSubspace});

  final SpaceTheme own;
  final bool isSubspace;

  @override
  State<_ThemeSheet> createState() => _ThemeSheetState();
}

class _ThemeSheetState extends State<_ThemeSheet> {
  late String? _accent = widget.own.accent;
  late String? _heading = widget.own.headingFont;
  late String? _body = widget.own.bodyFont;
  late String? _background = widget.own.background;

  Map<String, Object?> _yaml() => {
    'accent': ?_accent,
    if (_heading != null || _body != null)
      'font': {'heading': ?_heading, 'body': ?_body},
    'background': ?_background,
    if (widget.own.linePalette.isNotEmpty)
      'linePalette': widget.own.linePalette,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final inherit = widget.isSubspace ? 'Herdar' : 'Padrão';
    Widget swatch({
      required bool selected,
      required VoidCallback onTap,
      required String label,
      required Widget child,
    }) => Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.surface2,
            border: Border.all(
              color: selected ? t.textPrimary : t.borderDefault,
              width: selected ? 1.5 : 1,
            ),
            borderRadius: BorderRadius.circular(Radii.sm + 2),
          ),
          child: child,
        ),
      ),
    );

    Widget fontRow(String? value, ValueChanged<String?> onChanged) => Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        MetalChip(
          label: inherit,
          selected: value == null,
          onTap: () => onChanged(null),
        ),
        for (final entry in Fonts.choices.entries)
          MetalChip(
            label: entry.key,
            selected: Fonts.resolve(value) == entry.value,
            onTap: () => onChanged(entry.key),
          ),
      ],
    );

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader('Cor de destaque'),
          const SizedBox(height: Space.md),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              swatch(
                selected: _accent == null,
                onTap: () => setState(() => _accent = null),
                label: inherit,
                child: Icon(LucideIcons.ban, size: 16, color: t.textTertiary),
              ),
              for (final hex in linePalette)
                swatch(
                  selected: _accent?.toUpperCase() == hex,
                  onTap: () => setState(() => _accent = hex),
                  label: 'Destaque $hex',
                  child: ColorDot(color: parseHexColor(hex)!, size: 18),
                ),
            ],
          ),
          const SizedBox(height: Space.xl),
          const SectionHeader('Fonte dos títulos'),
          const SizedBox(height: Space.md),
          fontRow(_heading, (v) => setState(() => _heading = v)),
          const SizedBox(height: Space.xl),
          const SectionHeader('Fonte do texto'),
          const SizedBox(height: Space.md),
          fontRow(_body, (v) => setState(() => _body = v)),
          const SizedBox(height: Space.xl),
          const SectionHeader('Fundo'),
          const SizedBox(height: Space.md),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              swatch(
                selected: _background == null,
                onTap: () => setState(() => _background = null),
                label: inherit,
                child: Icon(LucideIcons.ban, size: 16, color: t.textTertiary),
              ),
              for (final hex in spaceBackgrounds)
                swatch(
                  selected: _background?.toUpperCase() == hex,
                  onTap: () => setState(() => _background = hex),
                  label: 'Fundo $hex',
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: parseHexColor(hex),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
            ],
          ),
          if (widget.isSubspace) ...[
            const SizedBox(height: Space.md),
            Text(
              'Opções em "Herdar" usam o tema do espaço pai.',
              style: TypeScale.caption.copyWith(color: t.textTertiary),
            ),
          ],
          const SizedBox(height: Space.xl),
          MetalButton(
            label: 'Aplicar tema',
            expand: true,
            onPressed: () => Navigator.of(context).pop(_yaml()),
          ),
        ],
      ),
    );
  }
}
