import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/components/buttons.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/node_shapes.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Turns typed text into a YAML-friendly value: numbers and booleans keep
/// their type (Obsidian reads them the same way), the rest stays a string.
Object parsePropertyValue(String input) {
  final text = input.trim();
  if (text == 'true') return true;
  if (text == 'false') return false;
  return int.tryParse(text) ?? double.tryParse(text) ?? text;
}

/// Single text field sheet. Pops with the text, or `''` when [removeLabel]
/// is tapped.
Future<String?> showTextSheet(
  BuildContext context, {
  required String title,
  String initial = '',
  String hint = '',
  String action = 'Salvar',
  String? removeLabel,
}) {
  return showGlassSheet<String>(
    context,
    builder: (context) => _TextSheet(
      title: title,
      initial: initial,
      hint: hint,
      action: action,
      removeLabel: removeLabel,
    ),
  );
}

class _TextSheet extends StatefulWidget {
  const new({
    required this.title,
    required this.initial,
    required this.hint,
    required this.action,
    this.removeLabel,
  });

  final String title;
  final String initial;
  final String hint;
  final String action;
  final String? removeLabel;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(widget.title),
        const SizedBox(height: Space.md),
        _Field(
          controller: _controller,
          hint: widget.hint,
          autofocus: true,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: Space.lg),
        Row(
          children: [
            if (widget.removeLabel != null) ...[
              MetalButton.ghost(
                label: widget.removeLabel!,
                onPressed: () => Navigator.of(context).pop(''),
              ),
              const Spacer(),
            ] else
              const Spacer(),
            MetalButton(label: widget.action, onPressed: _submit),
          ],
        ),
      ],
    );
  }
}

/// Key/value sheet for a new property.
Future<(String, String)?> showPropertySheet(BuildContext context) {
  return showGlassSheet<(String, String)>(
    context,
    builder: (context) => const _PropertySheet(),
  );
}

class _PropertySheet extends StatefulWidget {
  const new();

  @override
  State<_PropertySheet> createState() => _PropertySheetState();
}

class _PropertySheetState extends State<_PropertySheet> {
  final _key = TextEditingController();
  final _value = TextEditingController();

  @override
  void dispose() {
    _key.dispose();
    _value.dispose();
    super.dispose();
  }

  void _submit() {
    if (_key.text.trim().isEmpty) return;
    Navigator.of(context).pop((_key.text.trim(), _value.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Nova propriedade'),
        const SizedBox(height: Space.md),
        _Field(
          controller: _key,
          hint: 'Nome (ex.: tags, date, nota)',
          autofocus: true,
        ),
        const SizedBox(height: Space.sm),
        _Field(
          controller: _value,
          hint: 'Valor',
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: Space.lg),
        Align(
          alignment: Alignment.centerRight,
          child: MetalButton(label: 'Adicionar', onPressed: _submit),
        ),
      ],
    );
  }
}

/// Result of the appearance sheet: shape and color, null meaning "default".
typedef NodeAppearance = ({NodeShape? shape, String? color});

/// Node shape and color picker for a note.
Future<NodeAppearance?> showAppearanceSheet(
  BuildContext context, {
  NodeShape? shape,
  String? color,
}) {
  return showGlassSheet<NodeAppearance>(
    context,
    builder: (context) => _AppearanceSheet(shape: shape, color: color),
  );
}

class _AppearanceSheet extends StatefulWidget {
  const new({this.shape, this.color});

  final NodeShape? shape;
  final String? color;

  @override
  State<_AppearanceSheet> createState() => _AppearanceSheetState();
}

class _AppearanceSheetState extends State<_AppearanceSheet> {
  late NodeShape? _shape = widget.shape;
  late String? _color = widget.color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget option({
      required bool selected,
      required VoidCallback onTap,
      required Widget child,
      required String label,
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
            color: selected ? t.surface3 : t.surface2,
            border: Border.all(
              color: selected ? t.textPrimary : t.borderDefault,
            ),
            borderRadius: BorderRadius.circular(Radii.sm + 2),
          ),
          child: child,
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Formato do node'),
        const SizedBox(height: Space.md),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            option(
              selected: _shape == null,
              onTap: () => setState(() => _shape = null),
              label: 'Padrão do espaço',
              child: Text(
                'Auto',
                style: TypeScale.caption.copyWith(color: t.textSecondary),
              ),
            ),
            for (final shape in NodeShape.values)
              option(
                selected: _shape == shape,
                onTap: () => setState(() => _shape = shape),
                label: shape.key,
                child: NodeShapeIcon(
                  shape: shape,
                  color: t.textPrimary,
                  size: 16,
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.xl),
        const SectionHeader('Cor'),
        const SizedBox(height: Space.md),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            option(
              selected: _color == null,
              onTap: () => setState(() => _color = null),
              label: 'Sem cor',
              child: Icon(LucideIcons.ban, size: 16, color: t.textTertiary),
            ),
            for (final hex in linePalette)
              option(
                selected: _color?.toUpperCase() == hex,
                onTap: () => setState(() => _color = hex),
                label: 'Cor $hex',
                child: ColorDot(color: parseHexColor(hex)!, size: 18),
              ),
          ],
        ),
        const SizedBox(height: Space.xl),
        MetalButton(
          label: 'Aplicar',
          expand: true,
          onPressed: () =>
              Navigator.of(context).pop((shape: _shape, color: _color)),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const new({
    required this.controller,
    required this.hint,
    this.autofocus = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: Space.md + 2),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: t.surface2,
        border: Border.all(color: t.borderDefault),
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        onSubmitted: onSubmitted,
        cursorColor: t.textPrimary,
        style: TypeScale.body.copyWith(color: t.textPrimary),
        decoration: InputDecoration.collapsed(
          hintText: hint,
          hintStyle: TypeScale.body.copyWith(color: t.textTertiary),
        ),
      ),
    );
  }
}
