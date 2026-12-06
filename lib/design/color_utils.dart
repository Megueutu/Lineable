import 'package:material_ui/material_ui.dart';

/// Parses `#RGB`, `#RRGGBB` or `#AARRGGBB`. Returns null when invalid.
Color? parseHexColor(String? value) {
  if (value == null) return null;
  var hex = value.trim();
  if (hex.startsWith('#')) hex = hex.substring(1);
  if (hex.length == 3) hex = hex.split('').map((c) => '$c$c').join();
  if (hex.length == 6) hex = 'FF$hex';
  if (hex.length != 8) return null;
  final parsed = int.tryParse(hex, radix: 16);
  return parsed == null ? null : Color(parsed);
}

/// `#RRGGBB` for a color (alpha dropped).
String toHex(Color color) {
  final argb = color.toARGB32();
  return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// Default Line palette (`DESIGN.md` §2.4).
const linePalette = [
  '#E5484D',
  '#F76B15',
  '#FFC53D',
  '#46A758',
  '#12A594',
  '#0090FF',
  '#6E56CF',
  '#D6409F',
  '#8E8C99',
  '#C9CBD0',
];
