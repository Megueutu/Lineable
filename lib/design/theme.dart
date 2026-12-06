import 'package:lineable/design/tokens.dart';
import 'package:lineable/design/typography.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the app theme for a brightness, optionally overriding the accent
/// (used by per-Space theming).
ThemeData buildTheme(Brightness brightness, {Color? accent}) {
  final base = brightness == Brightness.dark
      ? LineableTokens.dark
      : LineableTokens.light;
  final tokens = accent == null ? base : base.copyWith(accent: accent);

  final textTheme = TextTheme(
    displaySmall: TypeScale.display,
    headlineSmall: TypeScale.titleL,
    titleMedium: TypeScale.titleM,
    bodyLarge: TypeScale.bodyL,
    bodyMedium: TypeScale.body,
    labelLarge: TypeScale.label,
    bodySmall: TypeScale.caption,
    labelSmall: TypeScale.overline,
  ).apply(bodyColor: tokens.textPrimary, displayColor: tokens.textPrimary);

  return ThemeData(
    brightness: brightness,
    useMaterial3: true,
    fontFamily: Fonts.ui,
    scaffoldBackgroundColor: tokens.bgBottom,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: tokens.textPrimary,
      onPrimary: tokens.bgBottom,
      secondary: tokens.accent,
      onSecondary: tokens.bgBottom,
      error: const Color(0xFFE5484D),
      onError: const Color(0xFFFFFFFF),
      surface: tokens.surface1,
      onSurface: tokens.textPrimary,
    ),
    textTheme: textTheme,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    extensions: [tokens],
  );
}
