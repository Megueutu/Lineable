import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:lineable/data/index/index_db.dart';
import 'package:lineable/data/vault/vault_repository.dart';
import 'package:lineable/domain/codecs.dart';
import 'package:lineable/domain/frontmatter.dart';
import 'package:lineable/domain/models.dart';

/// A Space card on the home screen.
class SpaceSummary {
  const new({
    required this.path,
    required this.title,
    required this.noteCount,
    required this.lineColors,
    required this.updatedAt,
    this.icon,
    this.accent,
  });

  final String path;
  final String title;
  final String? icon;
  final String? accent;
  final int noteCount;

  /// Colors of the Lines defined in the Space (for the card dots).
  final List<String?> lineColors;
  final DateTime updatedAt;

  int get lineCount => lineColors.length;
}

/// A note row in lists.
class NoteSummary {
  const new({
    required this.path,
    required this.id,
    required this.title,
    required this.folder,
    required this.updatedAt,
    this.icon,
    this.shape,
    this.color,
    this.date,
  });
  factory fromRow(EntryRow row) => NoteSummary(
    path: row.path,
    id: row.entryId,
    title: row.title,
    folder: row.folder,
    icon: row.icon,
    shape: NodeShape.parse(row.shape),
    color: row.color,
    date: row.date,
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row.mtime),
  );

  final String path;
  final String id;
  final String title;
  final String folder;
  final String? icon;
  final NodeShape? shape;
  final String? color;
  final String? date;
  final DateTime updatedAt;
}

/// A child of a folder (note, Line or folder).
class FolderChild {
  const new({
    required this.path,
    required this.kind,
    required this.title,
    required this.updatedAt,
    this.folderType,
    this.icon,
    this.color,
    this.childCount = 0,
  });

  final String path;

  /// `note`, `line` or `folder`.
  final String kind;
  final String title;
  final FolderType? folderType;
  final String? icon;
  final String? color;
  final int childCount;
  final DateTime updatedAt;
}

class GraphNode {
  const new({
    required this.key,
    required this.kind,
    required this.title,
    required this.path,
    this.shape,
    this.color,
    this.date,
  });

  /// Note id for notes/references, folder path for folders.
  final String key;
  final NodeKind kind;
  final String title;
  final String path;
  final NodeShape? shape;
  final String? color;
  final String? date;
}

class GraphEdge {
  const new({required this.from, required this.to, this.dir, this.label});

  final String from;
  final String to;
  final LinkDirection? dir;
  final String? label;
}

class ResolvedLine {
  const new({required this.def, required this.nodeIds});

  final LineDef def;

  /// Ordered ids of the notes in the Line that exist in the index.
  final List<String> nodeIds;
}

/// Everything needed to draw one Space.
class GraphData {
  const new({
    required this.space,
    required this.nodes,
    required this.edges,
    required this.lines,
  });

  final FolderMeta space;
  final List<GraphNode> nodes;
  final List<GraphEdge> edges;
  final List<ResolvedLine> lines;
}

/// Read side of the index.
class IndexQueries implements VaultLookup {
  new(this.db);

  final IndexDb db;

  // ------------------------------------------------------------- home

  Stream<List<SpaceSummary>> watchSpaces() => db
      .customSelect(
        '''
        SELECT f.path, f.title, f.icon, f.extra, f.mtime,
          (SELECT COUNT(*) FROM entries n WHERE n.kind = 'note'
             AND (n.folder = f.path OR substr(n.folder, 1, length(f.path) + 1) = f.path || '/')) AS note_count,
          (SELECT MAX(n.mtime) FROM entries n
             WHERE n.folder = f.path OR substr(n.folder, 1, length(f.path) + 1) = f.path || '/') AS last_mtime,
          (SELECT json_group_array(l.color) FROM entries l
             WHERE l.kind = 'line' AND l.folder = f.path) AS line_colors
        FROM entries f
        WHERE f.kind = 'folder' AND f.folder = '' AND f.folder_type = 'space'
        ORDER BY COALESCE(last_mtime, f.mtime) DESC
        ''',
        readsFrom: {db.entries},
      )
      .watch()
      .map(
        (rows) => [
          for (final r in rows)
            SpaceSummary(
              path: r.read<String>('path'),
              title: r.read<String>('title'),
              icon: r.readNullable<String>('icon'),
              accent: _themeAccent(r.readNullable<String>('extra')),
              noteCount: r.read<int>('note_count'),
              lineColors: [
                for (final c in jsonDecode(
                  r.read<String>('line_colors'),
                ) as List<Object?>)
                  c as String?,
              ],
              updatedAt: DateTime.fromMillisecondsSinceEpoch(
                r.readNullable<int>('last_mtime') ?? r.read<int>('mtime'),
              ),
            ),
        ],
      );

  /// Recently edited notes.
  Stream<List<NoteSummary>> watchRecentNotes({int limit = 30}) =>
      (db.select(db.entries)
            ..where((e) => e.kind.equals('note'))
            ..orderBy([(e) => OrderingTerm.desc(e.mtime)])
            ..limit(limit))
          .watch()
          .map((rows) => rows.map(NoteSummary.fromRow).toList());

  /// Notes with no connection in or out ("soltas").
  Stream<List<NoteSummary>> watchLooseNotes({int limit = 100}) => db
      .customSelect(
        '''
        SELECT e.* FROM entries e
        WHERE e.kind = 'note'
          AND NOT EXISTS (SELECT 1 FROM edges x WHERE x.from_path = e.path)
          AND NOT EXISTS (SELECT 1 FROM edges y WHERE y.to_id = e.entry_id)
        ORDER BY e.mtime DESC LIMIT ?
        ''',
        variables: [Variable(limit)],
        readsFrom: {db.entries, db.edges},
      )
      .watch()
      .map(
        (rows) => [
          for (final r in rows) NoteSummary.fromRow(db.entries.map(r.data)),
        ],
      );

  /// Notes with `pinned: true`.
  Stream<List<NoteSummary>> watchPinnedNotes() => db
      .customSelect(
        '''
        SELECT e.* FROM entries e JOIN props p ON p.path = e.path
        WHERE e.kind = 'note' AND p.key = 'pinned' AND p.value = 'true'
        ORDER BY e.title COLLATE NOCASE
        ''',
        readsFrom: {db.entries, db.props},
      )
      .watch()
      .map(
        (rows) => [
          for (final r in rows) NoteSummary.fromRow(db.entries.map(r.data)),
        ],
      );

  // ------------------------------------------------------------- search

  /// Full-text search over titles and bodies, best matches first.
  Future<List<NoteSummary>> search(String query, {int limit = 50}) async {
    final match = _ftsQuery(query);
    if (match == null) return const [];
    final rows = await db
        .customSelect(
          '''
          SELECT e.* FROM notes_fts f JOIN entries e ON e.path = f.path
          WHERE notes_fts MATCH ? ORDER BY bm25(notes_fts, 0, 5.0, 1.0) LIMIT ?
          ''',
          variables: [Variable(match), Variable(limit)],
          readsFrom: {db.entries},
        )
        .get();
    return [for (final r in rows) NoteSummary.fromRow(db.entries.map(r.data))];
  }

  /// Title prefix lookup for the `[[` autocomplete.
  Future<List<NoteSummary>> suggestTitles(
    String prefix, {
    int limit = 8,
  }) async {
    final match = _ftsQuery(prefix, titleOnly: true);
    if (match == null) {
      final rows =
          await (db.select(db.entries)
                ..where((e) => e.kind.equals('note'))
                ..orderBy([(e) => OrderingTerm.desc(e.mtime)])
                ..limit(limit))
              .get();
      return rows.map(NoteSummary.fromRow).toList();
    }
    final rows = await db
        .customSelect(
          '''
          SELECT e.* FROM notes_fts f JOIN entries e ON e.path = f.path
          WHERE notes_fts MATCH ? ORDER BY bm25(notes_fts, 0, 1.0, 0.0) LIMIT ?
          ''',
          variables: [Variable(match), Variable(limit)],
          readsFrom: {db.entries},
        )
        .get();
    return [for (final r in rows) NoteSummary.fromRow(db.entries.map(r.data))];
  }

  static String? _ftsQuery(String input, {bool titleOnly = false}) {
    final terms = input
        .toLowerCase()
        .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
        .where((t) => t.isNotEmpty)
        .map((t) => '"${t.replaceAll('"', '')}"*')
        .toList();
    if (terms.isEmpty) return null;
    final joined = terms.join(' ');
    return titleOnly ? 'title : ($joined)' : joined;
  }

  // ------------------------------------------------------------- entries

  @override
  Future<Set<String>> allNoteIds() async {
    final rows =
        await (db.selectOnly(db.entries)
              ..addColumns([db.entries.entryId])
              ..where(db.entries.kind.equals('note')))
            .get();
    return {for (final r in rows) r.read(db.entries.entryId)!};
  }

  /// Path of the note with [id], if indexed.
  Future<String?> pathOfNote(String id) async {
    final row =
        await (db.select(db.entries)
              ..where((e) => e.kind.equals('note') & e.entryId.equals(id))
              ..limit(1))
            .getSingleOrNull();
    return row?.path;
  }

  Future<EntryRow?> entry(String path) => (db.select(
    db.entries,
  )..where((e) => e.path.equals(path))).getSingleOrNull();

  Stream<EntryRow?> watchEntry(String path) => (db.select(
    db.entries,
  )..where((e) => e.path.equals(path))).watchSingleOrNull();

  /// Paths of notes that reference [id] (wikilinks or canvas links).
  @override
  Future<List<String>> referencingPaths(String id) async {
    final rows =
        await (db.selectOnly(db.edges, distinct: true)
              ..addColumns([db.edges.fromPath])
              ..where(db.edges.toId.equals(id)))
            .get();
    return [for (final r in rows) r.read(db.edges.fromPath)!];
  }

  /// Lines (paths) whose manual node list contains [id].
  @override
  Future<List<String>> linesContaining(String id) async {
    final rows =
        await (db.selectOnly(db.lineItems, distinct: true)
              ..addColumns([db.lineItems.linePath])
              ..where(db.lineItems.noteId.equals(id)))
            .get();
    return [for (final r in rows) r.read(db.lineItems.linePath)!];
  }

  /// Outgoing and incoming connections of a note, for the "Conexões" section.
  Stream<List<({NoteSummary note, String relation})>> watchConnections(
    String path,
  ) {
    return db
        .customSelect(
          '''
          SELECT e.*, 'out' AS relation, x.label AS label FROM edges x
            JOIN entries e ON e.kind = 'note' AND e.entry_id = x.to_id
            WHERE x.from_path = ?1
          UNION
          SELECT e.*, 'in' AS relation, x.label AS label FROM edges x
            JOIN entries src ON src.path = ?1
            JOIN entries e ON e.path = x.from_path
            WHERE x.to_id = src.entry_id
          ''',
          variables: [Variable(path)],
          readsFrom: {db.entries, db.edges},
        )
        .watch()
        .map(
          (rows) => [
            for (final r in rows)
              (
                note: NoteSummary.fromRow(db.entries.map(r.data)),
                relation:
                    r.readNullable<String>('label') ??
                    (r.read<String>('relation') == 'out'
                        ? 'menciona'
                        : 'backlink'),
              ),
          ],
        );
  }

  // ------------------------------------------------------------- folders

  Future<FolderMeta?> folder(String path) async {
    final row = await entry(path);
    if (row == null || row.kind != 'folder') return null;
    return _folderMeta(row);
  }

  Stream<FolderMeta?> watchFolder(String path) => watchEntry(
    path,
  ).map((row) => row == null || row.kind != 'folder' ? null : _folderMeta(row));

  /// Theme of a folder merged with its ancestors (`spec.md` §3.5).
  Future<SpaceTheme> effectiveTheme(String path) async {
    var theme = const SpaceTheme();
    var current = path;
    while (current.isNotEmpty) {
      final meta = await folder(current);
      if (meta != null) theme = theme.inheritFrom(meta.theme);
      current = folderOf(current);
    }
    return theme;
  }

  /// [effectiveTheme] re-evaluated whenever any folder changes.
  Stream<SpaceTheme> watchEffectiveTheme(String path) => db
      .customSelect(
        "SELECT MAX(mtime) AS m, COUNT(*) AS c FROM entries WHERE kind = 'folder'",
        readsFrom: {db.entries},
      )
      .watch()
      .asyncMap((_) => effectiveTheme(path))
      .distinct();

  Stream<List<FolderChild>> watchChildren(String folderPath) => db
      .customSelect(
        '''
        SELECT e.*,
          (SELECT COUNT(*) FROM entries c WHERE c.folder = e.path) AS child_count
        FROM entries e WHERE e.folder = ?
        ORDER BY CASE e.kind WHEN 'folder' THEN 0 WHEN 'line' THEN 1 ELSE 2 END,
          e.title COLLATE NOCASE
        ''',
        variables: [Variable(folderPath)],
        readsFrom: {db.entries},
      )
      .watch()
      .map(
        (rows) => [
          for (final r in rows)
            FolderChild(
              path: r.read<String>('path'),
              kind: r.read<String>('kind'),
              title: r.read<String>('title'),
              folderType: FolderType.parse(
                r.readNullable<String>('folder_type'),
              ),
              icon: r.readNullable<String>('icon'),
              color: r.readNullable<String>('color'),
              childCount: r.read<int>('child_count'),
              updatedAt: DateTime.fromMillisecondsSinceEpoch(
                r.read<int>('mtime'),
              ),
            ),
        ],
      );

  /// All folders (for "Salvar em" pickers), ordered by path.
  Future<List<FolderMeta>> allFolders() async {
    final rows =
        await (db.select(db.entries)
              ..where((e) => e.kind.equals('folder'))
              ..orderBy([(e) => OrderingTerm.asc(e.path)]))
            .get();
    return rows.map(_folderMeta).toList();
  }

  // ------------------------------------------------------------- graph

  /// Graph of a Space, recomputed only when something it shows changes:
  /// the Space itself, entries in its subtree (notes, folders, Lines, auto
  /// Line candidates) and notes its edges point to. Writes elsewhere in the
  /// vault do not rebuild it (`tech.md` §3).
  Stream<GraphData?> watchGraph(String spacePath) =>
      _scopeVersion(spacePath).asyncMap((_) => graph(spacePath));

  /// Cheap fingerprint of everything a Space view depends on.
  Stream<String> _scopeVersion(String spacePath) => db
      .customSelect(
        '''
        SELECT
          (SELECT IFNULL(MAX(mtime), 0) || ':' || COUNT(*) FROM entries
             WHERE path = ?1 OR folder = ?1
                OR substr(folder, 1, length(?1) + 1) = ?1 || '/') AS own,
          (SELECT COUNT(*) FROM edges x JOIN entries s ON s.path = x.from_path
             WHERE s.folder = ?1) AS edges,
          (SELECT IFNULL(MAX(t.mtime), 0) FROM edges x
             JOIN entries s ON s.path = x.from_path
             JOIN entries t ON t.entry_id = x.to_id AND t.kind = 'note'
             WHERE s.folder = ?1) AS targets
        ''',
        variables: [Variable(spacePath)],
        readsFrom: {db.entries, db.edges, db.lineItems},
      )
      .watch()
      .map((rows) {
        final r = rows.single;
        return '${r.read<String>('own')}|${r.read<int>('edges')}|'
            '${r.read<int>('targets')}';
      })
      .distinct();

  /// Version of one Line: its file, every note in its Space subtree (auto
  /// Lines can gain or lose members anywhere below) and its manual members
  /// wherever they live.
  Stream<String> watchLineVersion(String linePath, String folder) => db
      .customSelect(
        '''
        SELECT
          (SELECT IFNULL(MAX(mtime), 0) FROM entries WHERE path = ?1) AS line,
          (SELECT IFNULL(MAX(mtime), 0) || ':' || COUNT(*) FROM entries
             WHERE kind = 'note' AND (folder = ?2
                OR substr(folder, 1, length(?2) + 1) = ?2 || '/')) AS notes,
          (SELECT IFNULL(MAX(e.mtime), 0) FROM line_items li
             JOIN entries e ON e.entry_id = li.note_id
             WHERE li.line_path = ?1) AS members
        ''',
        variables: [Variable(linePath), Variable(folder)],
        readsFrom: {db.entries, db.lineItems},
      )
      .watch()
      .map((rows) {
        final r = rows.single;
        return '${r.read<int>('line')}|${r.read<String>('notes')}|'
            '${r.read<int>('members')}';
      })
      .distinct();

  /// Nodes (local notes, child folders, external references), edges between
  /// them and the Space's Lines.
  Future<GraphData?> graph(String spacePath) async {
    final space = await folder(spacePath);
    if (space == null) return null;

    final children = await (db.select(
      db.entries,
    )..where((e) => e.folder.equals(spacePath))).get();
    final nodes = <String, GraphNode>{};
    final localNotePaths = <String>[];
    for (final row in children) {
      switch (row.kind) {
        case 'note':
          localNotePaths.add(row.path);
          nodes[row.entryId] = GraphNode(
            key: row.entryId,
            kind: NodeKind.note,
            title: row.title,
            path: row.path,
            shape: NodeShape.parse(row.shape),
            color: row.color,
            date: row.date,
          );
        case 'folder':
          final type = FolderType.parse(row.folderType);
          nodes[row.path] = GraphNode(
            key: row.path,
            kind: type == FolderType.static
                ? NodeKind.static
                : NodeKind.subspace,
            title: row.title,
            path: row.path,
          );
      }
    }

    final localIds = {
      for (final n in nodes.values)
        if (n.kind == NodeKind.note) n.key,
    };
    final edges = <GraphEdge>[];
    final seenPairs = <String>{};

    if (localNotePaths.isNotEmpty) {
      // Outgoing edges from local notes, and incoming edges into them.
      final rows = await db
          .customSelect(
            '''
            SELECT src.entry_id AS from_id, src.folder AS from_folder, src.title AS from_title,
                   src.path AS from_path,
                   x.to_id, x.dir, x.label,
                   dst.path AS to_path, dst.folder AS to_folder, dst.title AS to_title
            FROM edges x
            JOIN entries src ON src.path = x.from_path
            JOIN entries dst ON dst.kind = 'note' AND dst.entry_id = x.to_id
            WHERE src.folder = ?1 OR dst.folder = ?1
            ''',
            variables: [Variable(spacePath)],
            readsFrom: {db.edges, db.entries},
          )
          .get();
      for (final r in rows) {
        final fromId = r.read<String>('from_id');
        final toId = r.read<String>('to_id');
        if (fromId == toId) continue;
        for (final (id, path, title) in [
          (fromId, r.read<String>('from_path'), r.read<String>('from_title')),
          (toId, r.read<String>('to_path'), r.read<String>('to_title')),
        ]) {
          if (!localIds.contains(id)) {
            nodes.putIfAbsent(
              id,
              () => GraphNode(
                key: id,
                kind: NodeKind.reference,
                title: title,
                path: path,
              ),
            );
          }
        }
        final pair = ([fromId, toId]..sort()).join('\u0000');
        if (!seenPairs.add(pair)) continue;
        final dir = r.readNullable<String>('dir');
        edges.add(
          GraphEdge(
            from: fromId,
            to: toId,
            dir: dir == null ? null : LinkDirection.parse(dir),
            label: r.readNullable<String>('label'),
          ),
        );
      }
    }

    final lines = await _resolveLines(
      spacePath,
      children.where((r) => r.kind == 'line'),
    );
    return GraphData(
      space: space,
      nodes: nodes.values.toList(),
      edges: edges,
      lines: lines,
    );
  }

  Future<List<ResolvedLine>> _resolveLines(
    String folderPath,
    Iterable<EntryRow> rows,
  ) async {
    final result = <ResolvedLine>[];
    for (final row in rows) {
      final def = LineCodec.decode(
        row.path,
        MarkdownDocument(data: _extra(row.extra), body: ''),
      );
      result.add(ResolvedLine(def: def, nodeIds: await lineNodeIds(def)));
    }
    return result;
  }

  /// Emits whenever any indexed entry changes (coarse trigger for views
  /// that combine several queries).
  Stream<void> watchChanges() => db
      .customSelect(
        'SELECT MAX(mtime) AS m, COUNT(*) AS c FROM entries',
        readsFrom: {db.entries, db.edges, db.lineItems},
      )
      .watch()
      .map((_) {});

  /// Notes for [ids], in the same order; unknown ids are skipped.
  Future<List<NoteSummary>> notesByIds(List<String> ids) async {
    if (ids.isEmpty) return const [];
    final rows = await (db.select(
      db.entries,
    )..where((e) => e.kind.equals('note') & e.entryId.isIn(ids))).get();
    final byId = {for (final r in rows) r.entryId: NoteSummary.fromRow(r)};
    return [for (final id in ids) ?byId[id]];
  }

  /// Ordered node ids of a Line: manual order, or the auto filter/sort.
  Future<List<String>> lineNodeIds(LineDef def) async {
    if (def.mode == LineMode.manual) {
      final existing = await allNoteIds();
      final ids = def.nodes.where(existing.contains).toList();
      if (def.sort == 'manual') return ids;
      return await _sortIds(ids, def.sort);
    }

    final where = <String>[
      "e.kind = 'note'",
      // Prefix test without LIKE ('_' and case folding match siblings).
      "(e.folder = ? OR substr(e.folder, 1, length(?) + 1) = ? || '/')",
    ];
    final variables = <Variable<Object>>[
      Variable(def.folder),
      Variable(def.folder),
      Variable(def.folder),
    ];
    for (final entry in def.filter.entries) {
      final value = entry.value?.toString() ?? '';
      if (entry.key == 'tag' || entry.key == 'tags') {
        where.add(
          'EXISTS (SELECT 1 FROM tags t WHERE t.path = e.path AND t.tag = ?)',
        );
      } else {
        where.add(
          'EXISTS (SELECT 1 FROM props p WHERE p.path = e.path AND p.key = ? AND p.value = ?)',
        );
        variables.add(Variable(entry.key));
      }
      variables.add(Variable(value));
    }
    final rows = await db
        .customSelect(
          'SELECT e.entry_id FROM entries e WHERE ${where.join(' AND ')} ORDER BY e.title COLLATE NOCASE',
          variables: variables,
          readsFrom: {db.entries, db.tags, db.props},
        )
        .get();
    final ids = [for (final r in rows) r.read<String>('entry_id')];
    return def.sort == 'manual' ? ids : await _sortIds(ids, def.sort);
  }

  Future<List<String>> _sortIds(List<String> ids, String sort) async {
    if (ids.isEmpty) return ids;
    final placeholders = List.filled(ids.length, '?').join(',');
    final String sql;
    final variables = <Variable<Object>>[for (final id in ids) Variable(id)];
    if (sort == 'date') {
      sql =
          "SELECT entry_id FROM entries WHERE kind = 'note' AND entry_id IN ($placeholders) "
          'ORDER BY date IS NULL, date, title COLLATE NOCASE';
    } else {
      sql =
          'SELECT e.entry_id FROM entries e LEFT JOIN props p ON p.path = e.path AND p.key = ? '
          "WHERE e.kind = 'note' AND e.entry_id IN ($placeholders) "
          'ORDER BY p.value IS NULL, p.value, e.title COLLATE NOCASE';
      variables.insert(0, Variable(sort));
    }
    final rows = await db
        .customSelect(
          sql,
          variables: variables,
          readsFrom: {db.entries, db.props},
        )
        .get();
    return [for (final r in rows) r.read<String>('entry_id')];
  }

  // ------------------------------------------------------------- positions

  Future<Map<String, (double, double)>> positions(String spacePath) async {
    final rows = await (db.select(
      db.nodePositions,
    )..where((p) => p.spacePath.equals(spacePath))).get();
    return {for (final r in rows) r.nodeKey: (r.x, r.y)};
  }

  Future<void> savePositions(
    String spacePath,
    Map<String, (double, double)> positions,
  ) async {
    await db.transaction(() async {
      await (db.delete(
        db.nodePositions,
      )..where((p) => p.spacePath.equals(spacePath))).go();
      await db.batch(
        (b) => b.insertAll(db.nodePositions, [
          for (final MapEntry(:key, value: (x, y)) in positions.entries)
            NodePositionsCompanion.insert(
              spacePath: spacePath,
              nodeKey: key,
              x: x,
              y: y,
            ),
        ]),
      );
    });
  }

  // ------------------------------------------------------------- helpers

  FolderMeta _folderMeta(EntryRow row) => FolderCodec.decode(
    row.path,
    MarkdownDocument(data: _extra(row.extra), body: ''),
    fallbackType: FolderType.parse(row.folderType) ?? FolderType.static,
  );

  static Map<String, Object?> _extra(String? json) {
    if (json == null || json.isEmpty) return const {};
    final decoded = jsonDecode(json);
    return decoded is Map<String, Object?> ? decoded : const {};
  }

  static String? _themeAccent(String? extra) {
    final theme = _extra(extra)['theme'];
    if (theme is Map<String, Object?>) return theme['accent'] as String?;
    return null;
  }
}
