import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/design/color_utils.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:lineable/domain/models.dart';
import 'package:material_ui/material_ui.dart';

/// Applies the effective theme of the folder at [path] (its own `theme:`
/// merged with its ancestors') to [child]: accent, fonts, background tint.
/// Other Spaces are unaffected because the override is scoped to the subtree.
class SpaceThemeScope extends ConsumerWidget {
  const new({required this.path, required this.child, super.key});

  /// Folder path; '' (vault root) applies no override.
  final String path;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = path.isEmpty
        ? const SpaceTheme()
        : ref.watch(effectiveThemeProvider(path)).value ?? const SpaceTheme();
    final base = Theme.of(context);
    final tokens = applySpaceTheme(context.tokens, theme);
    return Theme(
      data: base.copyWith(extensions: [tokens]),
      child: SpaceScope(path: path, theme: theme, child: child),
    );
  }
}

/// Tokens with a Space theme applied.
LineableTokens applySpaceTheme(LineableTokens tokens, SpaceTheme theme) {
  final background = parseHexColor(theme.background);
  return tokens.copyWith(
    accent: parseHexColor(theme.accent),
    bgTop: background == null
        ? null
        : Color.alphaBlend(background.withValues(alpha: 0.22), tokens.bgTop),
    headingFont: Fonts.resolve(theme.headingFont),
    bodyFont: Fonts.resolve(theme.bodyFont),
  );
}

/// Exposes the current Space folder and its effective theme to descendants
/// (Line palette in the Criar sheet, etc.).
class SpaceScope extends InheritedWidget {
  const new({
    required this.path,
    required this.theme,
    required super.child,
    super.key,
  });

  final String path;
  final SpaceTheme theme;

  static SpaceScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SpaceScope>();

  @override
  bool updateShouldNotify(SpaceScope old) =>
      old.path != path || old.theme != theme;
}
