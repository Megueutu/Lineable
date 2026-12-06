/// Reads and writes YAML frontmatter while preserving the user's formatting
/// (`spec.md` §3).
library;

import 'package:yaml/yaml.dart';
import 'package:yaml_edit/yaml_edit.dart';

const _fence = '---';

/// A Markdown document split into frontmatter and body.
class MarkdownDocument {
  const new({required this.data, required this.body, this.rawYaml});

  /// Frontmatter as plain Dart values (maps, lists, strings, numbers, bools).
  final Map<String, Object?> data;

  /// Everything after the closing fence.
  final String body;

  /// The original YAML text, kept so edits can preserve its formatting.
  final String? rawYaml;
}

/// Thrown when the frontmatter is not valid YAML or not a mapping.
class FrontmatterException implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => 'FrontmatterException: $message';
}

abstract final class Frontmatter {
  static final _opening = RegExp(r'^﻿?---[ \t]*\r?\n');
  static final _closing = RegExp(r'^---[ \t]*$', multiLine: true);

  /// Splits [content] into frontmatter and body. A document without
  /// frontmatter yields empty [MarkdownDocument.data].
  static MarkdownDocument parse(String content) {
    final open = _opening.firstMatch(content);
    if (open == null) return MarkdownDocument(data: const {}, body: content);

    final rest = content.substring(open.end);
    final close = _closing.firstMatch(rest);
    if (close == null) return MarkdownDocument(data: const {}, body: content);

    final rawYaml = rest.substring(0, close.start);
    var body = rest.substring(close.end);
    if (body.startsWith('\r\n')) {
      body = body.substring(2);
    } else if (body.startsWith('\n')) {
      body = body.substring(1);
    }

    return MarkdownDocument(
      data: _decode(rawYaml),
      body: body,
      rawYaml: rawYaml,
    );
  }

  /// Builds a new document from scratch.
  static String compose(Map<String, Object?> data, String body) {
    if (data.isEmpty) return body;
    final editor = YamlEditor('')..update([], _toYamlFriendly(data));
    return '$_fence\n${_ensureTrailingNewline(editor.toString())}$_fence\n$body';
  }

  /// Applies [set] and [remove] to the frontmatter of [content], keeping key
  /// order, comments and formatting of untouched entries.
  static String update(
    String content, {
    Map<String, Object?> set = const {},
    Set<String> remove = const {},
  }) {
    final doc = parse(content);
    if (doc.rawYaml == null || doc.rawYaml!.trim().isEmpty) {
      final data = {...doc.data, ...set}
        ..removeWhere((k, _) => remove.contains(k));
      return compose(data, doc.body);
    }

    final editor = YamlEditor(doc.rawYaml!);
    for (final entry in set.entries) {
      editor.update([entry.key], _toYamlFriendly(entry.value));
    }
    for (final key in remove) {
      if (doc.data.containsKey(key)) editor.remove([key]);
    }
    final yaml = editor.toString();
    if (yaml.trim().isEmpty || yaml.trim() == '{}') return doc.body;
    return '$_fence\n${_ensureTrailingNewline(yaml)}$_fence\n${doc.body}';
  }

  static Map<String, Object?> _decode(String rawYaml) {
    if (rawYaml.trim().isEmpty) return const {};
    final Object? node;
    try {
      node = loadYaml(rawYaml);
    } on YamlException catch (e) {
      throw FrontmatterException(e.message);
    }
    if (node == null) return const {};
    if (node is! YamlMap) {
      throw const FrontmatterException('frontmatter must be a mapping');
    }
    return _plainMap(node);
  }

  static Map<String, Object?> _plainMap(YamlMap map) => {
    for (final entry in map.entries) entry.key.toString(): _plain(entry.value),
  };

  static Object? _plain(Object? value) => switch (value) {
    final YamlMap m => _plainMap(m),
    final YamlList l => [for (final v in l) _plain(v)],
    _ => value,
  };

  static Object? _toYamlFriendly(Object? value) => switch (value) {
    final DateTime d => _formatDate(d),
    final Map<Object?, Object?> m => {
      for (final e in m.entries) e.key.toString(): _toYamlFriendly(e.value),
    },
    final Iterable<Object?> l => [for (final v in l) _toYamlFriendly(v)],
    _ => value,
  };

  static String _formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final date =
        '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
    if (d.hour == 0 && d.minute == 0 && d.second == 0) return date;
    return '${date}T${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
  }

  static String _ensureTrailingNewline(String s) =>
      s.endsWith('\n') ? s : '$s\n';
}
