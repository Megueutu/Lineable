/// Converts between Markdown documents and domain models.
library;

import 'package:lineable/domain/frontmatter.dart';
import 'package:lineable/domain/models.dart';

/// Frontmatter keys the app interprets on notes; anything else is a free
/// property (`spec.md` §3.3).
const reservedNoteKeys = {
  'title',
  'type',
  'icon',
  'banner',
  'avatar',
  'shape',
  'color',
  'tags',
  'date',
  'links',
};

const metaFileName = '_meta.md';
const lineSuffix = '.line.md';
const noteSuffix = '.md';

/// Kind of vault file, decided by its name.
enum VaultFileKind { note, line, folderMeta, other }

VaultFileKind kindOfPath(String path) {
  final name = path.split('/').last;
  if (name == metaFileName) return VaultFileKind.folderMeta;
  if (name.endsWith(lineSuffix)) return VaultFileKind.line;
  if (name.endsWith(noteSuffix) && !name.startsWith('_')) {
    return VaultFileKind.note;
  }
  return VaultFileKind.other;
}

String folderOf(String path) {
  final index = path.lastIndexOf('/');
  return index < 0 ? '' : path.substring(0, index);
}

String idOfNotePath(String path) {
  final name = path.split('/').last;
  return name.endsWith(lineSuffix)
      ? name.substring(0, name.length - lineSuffix.length)
      : name.substring(0, name.length - noteSuffix.length);
}

String? _string(Object? value) => switch (value) {
  null => null,
  final String s => s.trim().isEmpty ? null : s,
  final num n => n.toString(),
  final bool b => b.toString(),
  _ => null,
};

List<String> _stringList(Object? value) => switch (value) {
  final List<Object?> list => [for (final v in list) ?_string(v)],
  final String s when s.trim().isNotEmpty => [s],
  _ => const [],
};

Map<String, Object?> _map(Object? value) =>
    value is Map<String, Object?> ? value : const {};

abstract final class NoteCodec {
  static NoteMeta decode(String path, MarkdownDocument doc) {
    final data = doc.data;
    final id = idOfNotePath(path);
    return NoteMeta(
      id: id,
      path: path,
      folder: folderOf(path),
      title: _string(data['title']) ?? id,
      icon: _string(data['icon']),
      banner: _string(data['banner']),
      avatar: _string(data['avatar']),
      shape: NodeShape.parse(data['shape']),
      color: _string(data['color']),
      tags: _stringList(data['tags']),
      date: _string(data['date']),
      links: _links(data['links']),
      properties: {
        for (final entry in data.entries)
          if (!reservedNoteKeys.contains(entry.key)) entry.key: entry.value,
      },
    );
  }

  static List<LinkRef> _links(Object? value) {
    if (value is! List<Object?>) return const [];
    final links = <LinkRef>[];
    for (final item in value) {
      if (_string(item) case final to?) {
        links.add(LinkRef(to: to));
      } else if (item is Map<String, Object?>) {
        final to = _string(item['to']);
        if (to == null) continue;
        links.add(
          LinkRef(
            to: to,
            dir: LinkDirection.parse(item['dir']),
            label: _string(item['label']),
          ),
        );
      }
    }
    return links;
  }

  /// Serializes links: plain ids when undecorated, maps otherwise.
  static List<Object> encodeLinks(List<LinkRef> links) => [
    for (final link in links)
      if (link.dir == LinkDirection.none && link.label == null)
        link.to
      else
        {'to': link.to, 'dir': ?link.dir.key, 'label': ?link.label},
  ];

  /// Frontmatter for a brand-new note.
  static Map<String, Object?> initialData({
    required String title,
    List<String> tags = const [],
    List<LinkRef> links = const [],
  }) => {
    'title': title,
    if (tags.isNotEmpty) 'tags': tags,
    if (links.isNotEmpty) 'links': encodeLinks(links),
  };
}

abstract final class FolderCodec {
  static FolderMeta decode(
    String folderPath,
    MarkdownDocument doc, {
    FolderType fallbackType = FolderType.static,
  }) {
    final data = doc.data;
    final name = folderPath.split('/').last;
    final theme = _map(data['theme']);
    final font = _map(theme['font']);
    return FolderMeta(
      path: folderPath,
      type: FolderType.parse(data['type']) ?? fallbackType,
      title: _string(data['title']) ?? name,
      icon: _string(data['icon']),
      banner: _string(data['banner']),
      layout: GraphLayout.parse(data['layout']),
      shapes: {
        for (final entry in _map(data['shapes']).entries)
          ?_nodeKind(entry.key): ?NodeShape.parse(entry.value),
      },
      theme: SpaceTheme(
        accent: _string(theme['accent']),
        headingFont: _string(font['heading']),
        bodyFont: _string(font['body']),
        background: _string(theme['background']),
        linePalette: _stringList(theme['linePalette']),
      ),
      description: doc.body.trim(),
    );
  }

  static NodeKind? _nodeKind(String key) => switch (key) {
    'note' => NodeKind.note,
    'static' => NodeKind.static,
    'subspace' => NodeKind.subspace,
    'reference' => NodeKind.reference,
    _ => null,
  };

  static Map<String, Object?> initialData({
    required FolderType type,
    required String title,
  }) => {'type': type.key, 'title': title};
}

abstract final class LineCodec {
  static LineDef decode(String path, MarkdownDocument doc) {
    final data = doc.data;
    final id = idOfNotePath(path);
    return LineDef(
      id: id,
      path: path,
      folder: folderOf(path),
      title: _string(data['title']) ?? id,
      color: _string(data['color']),
      mode: data['mode'] == 'auto' ? LineMode.auto : LineMode.manual,
      nodes: _stringList(data['nodes']),
      sort: _string(data['sort']) ?? 'manual',
      filter: _map(data['filter']),
      description: doc.body.trim(),
    );
  }

  static Map<String, Object?> initialData({
    required String title,
    String? color,
    LineMode mode = LineMode.manual,
    List<String> nodes = const [],
  }) => {
    'type': 'line',
    'title': title,
    'color': ?color,
    'mode': mode.name,
    if (mode == LineMode.manual) 'nodes': nodes,
    'sort': 'manual',
  };
}

/// Finds `[[target]]` / `[[target|alias]]` / `[[target#heading|alias]]`.
abstract final class WikiLinks {
  static final _pattern = RegExp(
    r'\[\[([^\[\]|#]+)(?:#[^\[\]|]*)?(?:\|([^\[\]]+))?\]\]',
  );

  static List<WikiLink> extract(String body) => [
    for (final match in _pattern.allMatches(body))
      WikiLink(target: match.group(1)!.trim(), alias: match.group(2)?.trim()),
  ];

  /// Rewrites links whose target is [from] to point to [to], keeping aliases
  /// and heading anchors.
  static String rename(String body, String from, String to) =>
      body.replaceAllMapped(_pattern, (match) {
        if (match.group(1)!.trim() != from) return match.group(0)!;
        return match.group(0)!.replaceFirst(match.group(1)!, to);
      });

  static String format(String id, String title) =>
      title == id ? '[[$id]]' : '[[$id|$title]]';
}

/// Resolves the shape of a node (`spec.md` §3.7): the note's own `shape`,
/// then the Space default for its kind, then the app default.
NodeShape resolveShape({
  required NodeKind kind,
  NodeShape? own,
  Map<NodeKind, NodeShape> spaceDefaults = const {},
}) {
  if (own != null) return own;
  if (spaceDefaults[kind] case final shape?) return shape;
  return switch (kind) {
    NodeKind.note || NodeKind.reference => NodeShape.circle,
    NodeKind.static => NodeShape.roundedSquare,
    NodeKind.subspace => NodeShape.hexagon,
  };
}
