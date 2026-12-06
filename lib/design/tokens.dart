import 'dart:ui' show lerpDouble;

import 'package:lineable/design/typography.dart';
import 'package:material_ui/material_ui.dart';

/// Design tokens mirrored 1:1 from `DESIGN.md`.
///
/// Read them with `context.tokens` (see [LineableTokensX]).
@immutable
class LineableTokens extends ThemeExtension<LineableTokens> {
  const new({
    required this.bgTop,
    required this.bgBottom,
    required this.surface1,
    required this.surface2,
    required this.surface3,
    required this.glassFill,
    required this.glassBar,
    required this.borderSubtle,
    required this.borderDefault,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.nodeFill,
    required this.accent,
    required this.metalChrome,
    required this.metalButton,
    required this.metalBadge,
    required this.metalEdge,
    required this.metalEdgeStrong,
    required this.metalDot,
    required this.brushedTexture,
    required this.brushedOpacity,
    this.reduceTransparency = false,
    this.headingFont = Fonts.display,
    this.bodyFont = Fonts.ui,
  });

  // Neutrals
  final Color bgTop;
  final Color bgBottom;
  final Color surface1;
  final Color surface2;
  final Color surface3;
  final Color glassFill;
  final Color glassBar;
  final Color borderSubtle;
  final Color borderDefault;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color nodeFill;

  /// User accent (per Space). Defaults to silver.
  final Color accent;

  // Metal
  final Gradient metalChrome;
  final Gradient metalButton;
  final Gradient metalBadge;
  final Gradient metalEdge;
  final Gradient metalEdgeStrong;
  final Gradient metalDot;

  /// Whether the brushed background texture is drawn.
  final bool brushedTexture;
  final double brushedOpacity;

  /// Font family for titles and headings (per Space, `theme.font.heading`).
  final String headingFont;

  /// Font family for note bodies (per Space, `theme.font.body`).
  final String bodyFont;

  /// Glass surfaces render as solid `surface2` (`DESIGN.md` §5).
  final bool reduceTransparency;

  static const defaultAccent = Color(0xFFC9CBD0);

  static const dark = LineableTokens(
    bgTop: Color(0xFF111214),
    bgBottom: Color(0xFF0A0A0B),
    surface1: Color(0xFF101113),
    surface2: Color(0xFF17181B),
    surface3: Color(0xFF1F2024),
    glassFill: Color(0xC718191C),
    glassBar: Color(0x8C111214),
    borderSubtle: Color(0x0FFFFFFF),
    borderDefault: Color(0x14FFFFFF),
    textPrimary: Color(0xFFF4F4F5),
    textSecondary: Color(0xFF9A9DA3),
    textTertiary: Color(0xFF6B6F76),
    nodeFill: Color(0xFF1A1B1E),
    accent: defaultAccent,
    metalChrome: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFFFFFFFF),
        Color(0xFFC9CBD0),
        Color(0xFF7E828A),
        Color(0xFFE6E7EA),
      ],
      stops: [0, 0.45, 0.55, 1],
    ),
    metalButton: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFFFAFAFB),
        Color(0xFFC9CBD0),
        Color(0xFFA9ACB2),
        Color(0xFFE4E5E8),
      ],
      stops: [0, 0.5, 0.51, 1],
    ),
    metalBadge: LinearGradient(
      begin: Alignment(-0.7, -1),
      end: Alignment(0.7, 1),
      colors: [
        Color(0xFFF2F3F5),
        Color(0xFF9EA2A9),
        Color(0xFF5D6168),
        Color(0xFFD7D9DD),
      ],
      stops: [0, 0.48, 0.52, 1],
    ),
    metalEdge: LinearGradient(
      begin: Alignment(-0.35, -1),
      end: Alignment(0.35, 1),
      colors: [Color(0x59FFFFFF), Color(0x0AFFFFFF), Color(0x2EFFFFFF)],
      stops: [0, 0.4, 1],
    ),
    metalEdgeStrong: LinearGradient(
      begin: Alignment(-0.35, -1),
      end: Alignment(0.35, 1),
      colors: [Color(0x66FFFFFF), Color(0x0DFFFFFF), Color(0x33FFFFFF)],
      stops: [0, 0.5, 1],
    ),
    metalDot: LinearGradient(
      begin: Alignment(-0.7, -1),
      end: Alignment(0.7, 1),
      colors: [Color(0xFFE6E7EA), Color(0xFF7E828A)],
    ),
    brushedTexture: true,
    brushedOpacity: 0.012,
  );

  static const light = LineableTokens(
    bgTop: Color(0xFFF7F7F8),
    bgBottom: Color(0xFFEEEEF0),
    surface1: Color(0xFFFFFFFF),
    surface2: Color(0xFFFAFAFB),
    surface3: Color(0xFFF0F0F2),
    glassFill: Color(0xB8FFFFFF),
    glassBar: Color(0x99F7F7F8),
    borderSubtle: Color(0x0F000000),
    borderDefault: Color(0x17000000),
    textPrimary: Color(0xFF111214),
    textSecondary: Color(0xFF5E6168),
    textTertiary: Color(0xFF8C8F96),
    nodeFill: Color(0xFFFFFFFF),
    accent: Color(0xFF6B6F76),
    metalChrome: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF2A2C30), Color(0xFF6B6F76), Color(0xFF1A1B1E)],
      stops: [0, 0.5, 1],
    ),
    metalButton: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFFFAFAFB),
        Color(0xFFC9CBD0),
        Color(0xFFA9ACB2),
        Color(0xFFE4E5E8),
      ],
      stops: [0, 0.5, 0.51, 1],
    ),
    metalBadge: LinearGradient(
      begin: Alignment(-0.7, -1),
      end: Alignment(0.7, 1),
      colors: [
        Color(0xFFF2F3F5),
        Color(0xFF9EA2A9),
        Color(0xFF5D6168),
        Color(0xFFD7D9DD),
      ],
      stops: [0, 0.48, 0.52, 1],
    ),
    metalEdge: LinearGradient(
      begin: Alignment(-0.35, -1),
      end: Alignment(0.35, 1),
      colors: [Color(0x33000000), Color(0x0A000000), Color(0x1F000000)],
      stops: [0, 0.4, 1],
    ),
    metalEdgeStrong: LinearGradient(
      begin: Alignment(-0.35, -1),
      end: Alignment(0.35, 1),
      colors: [Color(0x40000000), Color(0x0D000000), Color(0x26000000)],
      stops: [0, 0.5, 1],
    ),
    metalDot: LinearGradient(
      begin: Alignment(-0.7, -1),
      end: Alignment(0.7, 1),
      colors: [Color(0xFF9EA2A9), Color(0xFF3A3C41)],
    ),
    brushedTexture: false,
    brushedOpacity: 0,
  );

  @override
  LineableTokens copyWith({
    Color? accent,
    Color? bgTop,
    bool? brushedTexture,
    bool? reduceTransparency,
    String? headingFont,
    String? bodyFont,
  }) {
    return LineableTokens(
      bgTop: bgTop ?? this.bgTop,
      bgBottom: bgBottom,
      surface1: surface1,
      surface2: surface2,
      surface3: surface3,
      glassFill: glassFill,
      glassBar: glassBar,
      borderSubtle: borderSubtle,
      borderDefault: borderDefault,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      textTertiary: textTertiary,
      nodeFill: nodeFill,
      accent: accent ?? this.accent,
      metalChrome: metalChrome,
      metalButton: metalButton,
      metalBadge: metalBadge,
      metalEdge: metalEdge,
      metalEdgeStrong: metalEdgeStrong,
      metalDot: metalDot,
      brushedTexture: brushedTexture ?? this.brushedTexture,
      brushedOpacity: brushedOpacity,
      reduceTransparency: reduceTransparency ?? this.reduceTransparency,
      headingFont: headingFont ?? this.headingFont,
      bodyFont: bodyFont ?? this.bodyFont,
    );
  }

  @override
  LineableTokens lerp(covariant LineableTokens? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    Gradient g(Gradient a, Gradient b) => Gradient.lerp(a, b, t)!;
    return LineableTokens(
      bgTop: c(bgTop, other.bgTop),
      bgBottom: c(bgBottom, other.bgBottom),
      surface1: c(surface1, other.surface1),
      surface2: c(surface2, other.surface2),
      surface3: c(surface3, other.surface3),
      glassFill: c(glassFill, other.glassFill),
      glassBar: c(glassBar, other.glassBar),
      borderSubtle: c(borderSubtle, other.borderSubtle),
      borderDefault: c(borderDefault, other.borderDefault),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textTertiary: c(textTertiary, other.textTertiary),
      nodeFill: c(nodeFill, other.nodeFill),
      accent: c(accent, other.accent),
      metalChrome: g(metalChrome, other.metalChrome),
      metalButton: g(metalButton, other.metalButton),
      metalBadge: g(metalBadge, other.metalBadge),
      metalEdge: g(metalEdge, other.metalEdge),
      metalEdgeStrong: g(metalEdgeStrong, other.metalEdgeStrong),
      metalDot: g(metalDot, other.metalDot),
      brushedTexture: t < 0.5 ? brushedTexture : other.brushedTexture,
      brushedOpacity: lerpDouble(brushedOpacity, other.brushedOpacity, t)!,
      reduceTransparency: t < 0.5
          ? reduceTransparency
          : other.reduceTransparency,
      headingFont: t < 0.5 ? headingFont : other.headingFont,
      bodyFont: t < 0.5 ? bodyFont : other.bodyFont,
    );
  }
}

/// Spacing scale (4pt grid).
abstract final class Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double x3 = 32;
  static const double x4 = 40;

  /// Horizontal screen margin.
  static const double screen = 20;
}

/// Corner radii.
abstract final class Radii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 22;
}

/// Motion durations and curves.
abstract final class Motion {
  static const fast = Duration(milliseconds: 160);
  static const base = Duration(milliseconds: 240);
  static const focus = Duration(milliseconds: 320);
  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeInOutCubic;
}

/// Glass recipe.
abstract final class Glass {
  static const double blur = 24;
}

extension LineableTokensX on BuildContext {
  LineableTokens get tokens => Theme.of(this).extension<LineableTokens>()!;
}
