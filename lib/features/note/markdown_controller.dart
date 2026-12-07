import 'package:lineable/design/typography.dart';
import 'package:material_ui/material_ui.dart';

/// Colors used by [MarkdownEditingController].
@immutable
class MarkdownPalette {
  const new({
    required this.text,
    required this.muted,
    required this.marker,
    required this.link,
    required this.codeBackground,
  });

  final Color text;
  final Color muted;

  /// Syntax characters (`#`, `**`, `[[`), kept visible but quiet.
  final Color marker;
  final Color link;
  final Color codeBackground;

  @override
  bool operator ==(Object other) =>
      other is MarkdownPalette &&
      other.text == text &&
      other.muted == muted &&
      other.marker == marker &&
      other.link == link &&
      other.codeBackground == codeBackground;

  @override
  int get hashCode => Object.hash(text, muted, marker, link, codeBackground);
}

/// Text controller that styles Markdown as it is typed ("live preview").
///
/// Every character stays in the text (markers are only dimmed), so cursor
/// positions map 1:1 to the file. Lines are styled independently and cached
/// by content, which keeps typing smooth in large notes: only edited lines
/// are re-parsed.
class MarkdownEditingController extends TextEditingController {
  new({super.text});

  MarkdownPalette? _palette;
  TextStyle? _base;
  final _cache = <String, TextSpan>{};

  static const _maxCache = 4000;

  /// Above this many characters the note is shown unstyled: re-splitting a
  /// huge text on every keystroke would make typing lag.
  static const plainThreshold = 200000;

  static final _heading = RegExp(r'^(#{1,6})(\s+)(.*)$');
  static final _quote = RegExp(r'^(\s*>\s?)(.*)$');
  static final _task = RegExp(r'^(\s*[-*+]\s+\[[ xX]\]\s+)(.*)$');
  static final _bullet = RegExp(r'^(\s*(?:[-*+]|\d+[.)])\s+)(.*)$');
  static final _inline = RegExp(
    r'(\[\[[^\[\]]+\]\])' // wikilink
    '|(`[^`]+`)' // code
    r'|(\*\*[^*]+\*\*|__[^_]+__)' // bold
    r'|(\*[^*\s][^*]*\*|_[^_\s][^_]*_)' // italic
    '|(~~[^~]+~~)' // strike
    r'|(#[\p{L}\p{N}_/-]+)', // tag
    unicode: true,
  );

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    required bool withComposing,
    TextStyle? style,
  }) {
    final palette = _palette;
    final base = style ?? const TextStyle();
    if (palette == null || text.length > plainThreshold) {
      return super.buildTextSpan(
        context: context,
        withComposing: withComposing,
        style: base,
      );
    }
    final composing = value.composing;
    final hasComposing =
        withComposing && composing.isValid && !composing.isCollapsed;
    if (base != _base) {
      _base = base;
      _cache.clear();
    }
    final lines = text.split('\n');
    final children = <InlineSpan>[];
    var inFence = false;
    var offset = 0;
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final start = offset;
      offset += line.length + 1;
      final fence = line.trimLeft().startsWith('```');
      if (hasComposing &&
          composing.start >= start &&
          composing.end <= start + line.length) {
        // The line being composed by the IME is drawn plain with the
        // underline, so the keyboard's pending word stays visible.
        children.add(_composingLine(line, composing, start, base));
        if (fence) inFence = !inFence;
      } else if (fence || inFence) {
        children.add(_codeLine(line, palette, base));
        if (fence) inFence = !inFence;
      } else {
        children.add(_styledLine(line, palette, base));
      }
      if (i < lines.length - 1) children.add(const TextSpan(text: '\n'));
    }
    return TextSpan(style: base, children: children);
  }

  TextSpan _composingLine(
    String line,
    TextRange composing,
    int lineStart,
    TextStyle base,
  ) {
    final a = composing.start - lineStart;
    final b = composing.end - lineStart;
    return TextSpan(
      children: [
        TextSpan(text: line.substring(0, a)),
        TextSpan(
          text: line.substring(a, b),
          style: const TextStyle(decoration: TextDecoration.underline),
        ),
        TextSpan(text: line.substring(b)),
      ],
    );
  }

  /// Sets the palette. Call from the owning widget's `build` before the
  /// text field builds; it does not notify (the field is rebuilding anyway).
  void setPalette(MarkdownPalette palette) {
    if (palette == _palette) return;
    _palette = palette;
    _cache.clear();
  }

  /// Number of cached styled lines (tests).
  @visibleForTesting
  int get debugCachedLines => _cache.length;

  TextSpan _styledLine(String line, MarkdownPalette p, TextStyle base) {
    final cached = _cache[line];
    if (cached != null) return cached;
    final span = _parseLine(line, p, base);
    if (_cache.length > _maxCache) _cache.clear();
    _cache[line] = span;
    return span;
  }

  TextSpan _parseLine(String line, MarkdownPalette p, TextStyle base) {
    final marker = TextStyle(color: p.marker);
    if (_heading.firstMatch(line) case final m?) {
      final level = m.group(1)!.length;
      final size = switch (level) {
        1 => 26.0,
        2 => 21.0,
        3 => 18.0,
        _ => 16.0,
      };
      final heading = TextStyle(
        fontFamily: Fonts.display,
        fontSize: size,
        height: 1.35,
        fontWeight: FontWeight.w600,
        color: p.text,
      );
      return TextSpan(
        style: heading,
        children: [
          TextSpan(text: '${m.group(1)}${m.group(2)}', style: marker),
          ..._inlineSpans(m.group(3)!, p, heading),
        ],
      );
    }
    if (_quote.firstMatch(line) case final m?) {
      final quote = TextStyle(color: p.muted, fontStyle: FontStyle.italic);
      return TextSpan(
        children: [
          TextSpan(text: m.group(1), style: marker),
          TextSpan(style: quote, children: _inlineSpans(m.group(2)!, p, quote)),
        ],
      );
    }
    if (_task.firstMatch(line) case final m?) {
      final done = m.group(1)!.toLowerCase().contains('[x]');
      final rest = done
          ? TextStyle(color: p.muted, decoration: TextDecoration.lineThrough)
          : const TextStyle();
      return TextSpan(
        children: [
          TextSpan(
            text: m.group(1),
            style: marker.copyWith(fontWeight: FontWeight.w600),
          ),
          TextSpan(style: rest, children: _inlineSpans(m.group(2)!, p, base)),
        ],
      );
    }
    if (_bullet.firstMatch(line) case final m?) {
      return TextSpan(
        children: [
          TextSpan(
            text: m.group(1),
            style: marker.copyWith(fontWeight: FontWeight.w700),
          ),
          ..._inlineSpans(m.group(2)!, p, base),
        ],
      );
    }
    return TextSpan(children: _inlineSpans(line, p, base));
  }

  List<InlineSpan> _inlineSpans(String text, MarkdownPalette p, TextStyle on) {
    if (text.isEmpty) return const [];
    final marker = TextStyle(color: p.marker);
    final out = <InlineSpan>[];
    var last = 0;
    for (final m in _inline.allMatches(text)) {
      if (m.start > last) {
        out.add(TextSpan(text: text.substring(last, m.start)));
      }
      final token = m.group(0)!;
      if (m.group(1) != null) {
        out.add(
          TextSpan(
            children: [
              TextSpan(text: '[[', style: marker),
              TextSpan(
                text: token.substring(2, token.length - 2),
                style: TextStyle(
                  color: p.link,
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.underline,
                  decorationColor: p.link.withValues(alpha: 0.4),
                ),
              ),
              TextSpan(text: ']]', style: marker),
            ],
          ),
        );
      } else if (m.group(2) != null) {
        out.add(
          TextSpan(
            text: token,
            style: TextStyle(
              fontFamily: Fonts.mono,
              fontSize: (on.fontSize ?? 15) * 0.9,
              backgroundColor: p.codeBackground,
            ),
          ),
        );
      } else if (m.group(3) != null) {
        out.add(
          _wrapped(
            token,
            2,
            marker,
            const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      } else if (m.group(4) != null) {
        out.add(
          _wrapped(
            token,
            1,
            marker,
            const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      } else if (m.group(5) != null) {
        out.add(
          _wrapped(
            token,
            2,
            marker,
            TextStyle(color: p.muted, decoration: TextDecoration.lineThrough),
          ),
        );
      } else {
        out.add(
          TextSpan(
            text: token,
            style: TextStyle(color: p.link),
          ),
        );
      }
      last = m.end;
    }
    if (last < text.length) out.add(TextSpan(text: text.substring(last)));
    return out;
  }

  static TextSpan _wrapped(
    String token,
    int width,
    TextStyle marker,
    TextStyle inner,
  ) => TextSpan(
    children: [
      TextSpan(text: token.substring(0, width), style: marker),
      TextSpan(
        text: token.substring(width, token.length - width),
        style: inner,
      ),
      TextSpan(text: token.substring(token.length - width), style: marker),
    ],
  );

  TextSpan _codeLine(String line, MarkdownPalette p, TextStyle base) =>
      TextSpan(
        text: line,
        style: TextStyle(
          fontFamily: Fonts.mono,
          fontSize: (base.fontSize ?? 15) * 0.9,
          color: p.muted,
          backgroundColor: p.codeBackground,
        ),
      );

  // ------------------------------------------------------------ editing ops

  /// Wraps the selection with [left]/[right] (or inserts them around the
  /// cursor) — bold, italic, code.
  void wrapSelection(String left, [String? right]) {
    final r = right ?? left;
    final sel = selection.isValid
        ? selection
        : TextSelection.collapsed(offset: text.length);
    final selected = sel.textInside(text);
    final next =
        sel.textBefore(text) + left + selected + r + sel.textAfter(text);
    value = TextEditingValue(
      text: next,
      selection: selected.isEmpty
          ? TextSelection.collapsed(offset: sel.start + left.length)
          : TextSelection(
              baseOffset: sel.start + left.length,
              extentOffset: sel.start + left.length + selected.length,
            ),
    );
  }

  /// Toggles a line prefix (`# `, `- `, `- [ ] `, `> `) on the cursor line.
  void toggleLinePrefix(String prefix) {
    final sel = selection.isValid
        ? selection
        : TextSelection.collapsed(offset: text.length);
    final start = sel.start == 0
        ? 0
        : text.lastIndexOf('\n', sel.start - 1) + 1;
    final line = text.substring(start);
    if (line.startsWith(prefix)) {
      value = TextEditingValue(
        text: text.replaceRange(start, start + prefix.length, ''),
        selection: TextSelection.collapsed(
          offset: (sel.start - prefix.length).clamp(start, text.length),
        ),
      );
    } else {
      value = TextEditingValue(
        text: text.replaceRange(start, start, prefix),
        selection: TextSelection.collapsed(offset: sel.start + prefix.length),
      );
    }
  }

  /// The text typed after an unclosed `[[` before the cursor, or null.
  String? get wikiQuery {
    final sel = selection;
    if (!sel.isValid || !sel.isCollapsed) return null;
    // Only look a short way back: a query is at most 60 characters, so
    // scanning the whole note on every keystroke is wasted work.
    final from = sel.start > 64 ? sel.start - 64 : 0;
    final before = text.substring(from, sel.start);
    final open = before.lastIndexOf('[[');
    if (open < 0) return null;
    final query = before.substring(open + 2);
    if (query.contains(']') || query.contains('\n') || query.length > 60) {
      return null;
    }
    return query;
  }

  /// Replaces the pending `[[query` with a complete link.
  void completeWikiLink(String link) {
    final query = wikiQuery;
    if (query == null) return;
    final end = selection.start;
    final start = end - query.length - 2;
    var after = text.substring(end);
    if (after.startsWith(']]')) after = after.substring(2);
    final next = text.substring(0, start) + link + after;
    value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: start + link.length),
    );
  }
}
