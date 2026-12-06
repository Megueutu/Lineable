import 'package:material_ui/material_ui.dart';

/// Font families bundled in `assets/fonts/` (variable fonts).
abstract final class Fonts {
  static const display = 'InterTight';
  static const ui = 'Inter';
  static const mono = 'JetBrainsMono';
}

TextStyle _style({
  required String family,
  required double size,
  required double height,
  required FontWeight weight,
  required double trackingEm,
}) {
  return TextStyle(
    fontFamily: family,
    fontSize: size,
    height: height,
    fontWeight: weight,
    // Variable fonts need the wght axis set explicitly.
    fontVariations: [FontVariation.weight(weight.value.toDouble())],
    letterSpacing: size * trackingEm,
  );
}

/// Type scale from `DESIGN.md` §3. Colors are applied by the theme.
abstract final class TypeScale {
  static final TextStyle display = _style(
    family: Fonts.display,
    size: 32,
    height: 1.1,
    weight: FontWeight.w600,
    trackingEm: -0.035,
  );
  static final TextStyle titleL = _style(
    family: Fonts.display,
    size: 24,
    height: 1.15,
    weight: FontWeight.w600,
    trackingEm: -0.03,
  );
  static final TextStyle titleM = _style(
    family: Fonts.display,
    size: 18,
    height: 1.2,
    weight: FontWeight.w600,
    trackingEm: -0.02,
  );
  static final TextStyle bodyL = _style(
    family: Fonts.ui,
    size: 15,
    height: 1.45,
    weight: FontWeight.w500,
    trackingEm: -0.01,
  );
  static final TextStyle body = _style(
    family: Fonts.ui,
    size: 14,
    height: 1.45,
    weight: FontWeight.w400,
    trackingEm: -0.01,
  );
  static final TextStyle label = _style(
    family: Fonts.ui,
    size: 13,
    height: 1.3,
    weight: FontWeight.w500,
    trackingEm: 0,
  );
  static final TextStyle caption = _style(
    family: Fonts.ui,
    size: 12,
    height: 1.3,
    weight: FontWeight.w400,
    trackingEm: 0,
  );
  static final TextStyle overline = _style(
    family: Fonts.ui,
    size: 12,
    height: 1.2,
    weight: FontWeight.w600,
    trackingEm: 0.1,
  );
  static final TextStyle mono = _style(
    family: Fonts.mono,
    size: 13,
    height: 1.5,
    weight: FontWeight.w400,
    trackingEm: 0,
  );
}
