/// Vault ids: file names derived from titles (`spec.md` §3.3).
library;

const _maxLength = 80;
const _fallback = 'nota';

const _diacritics = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'ā': 'a',
  'ç': 'c',
  'ć': 'c',
  'č': 'c',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ē': 'e',
  'ě': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ī': 'i',
  'ñ': 'n',
  'ń': 'n',
  'ň': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'ō': 'o',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ū': 'u',
  'ů': 'u',
  'ý': 'y',
  'ÿ': 'y',
  'š': 's',
  'ś': 's',
  'ž': 'z',
  'ź': 'z',
  'ż': 'z',
  'ř': 'r',
  'ď': 'd',
  'ť': 't',
  'ł': 'l',
  'ß': 'ss',
  'æ': 'ae',
  'œ': 'oe',
};

final _nonAlnum = RegExp('[^a-z0-9]+');
final _edgeDashes = RegExp(r'^-+|-+$');
final _validId = RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$');

/// Converts a title into a file-name-safe id.
///
/// `Ano Novo Chinês` → `ano-novo-chines`. Never returns an empty string.
String slugify(String title) {
  final lower = title.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_diacritics[char] ?? char);
  }
  var slug = buffer
      .toString()
      .replaceAll(_nonAlnum, '-')
      .replaceAll(_edgeDashes, '');
  if (slug.length > _maxLength) {
    slug = slug.substring(0, _maxLength).replaceAll(_edgeDashes, '');
  }
  return slug.isEmpty ? _fallback : slug;
}

/// Returns [base] or the first `base-N` (N ≥ 2) for which [exists] is false.
String uniqueId(String base, bool Function(String id) exists) {
  if (!exists(base)) return base;
  for (var n = 2; ; n++) {
    final candidate = '$base-$n';
    if (!exists(candidate)) return candidate;
  }
}

/// Whether [id] is a well-formed id (lowercase, digits, single dashes).
bool isValidId(String id) => id.length <= _maxLength && _validId.hasMatch(id);
