import 'dart:convert';
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:lineable/data/index/index_db.dart';
import 'package:lineable/data/vault/vault_repository.dart';
import 'package:lineable/data/vault/vault_storage.dart';
import 'package:lineable/domain/codecs.dart';
import 'package:lineable/domain/frontmatter.dart';
import 'package:lineable/domain/models.dart';

/// Result of a sync pass.
class IndexStats {
  const new({
    required this.scanned,
    required this.updated,
    required this.removed,
    this.skipped = const [],
  });

  final int scanned;
  final int updated;
  final int removed;

  /// Files that could not be read (bad encoding, permissions). They are
  /// left out of the index instead of failing the whole sync.
  final List<String> skipped;

  @override
  String toString() =>
      'IndexStats(scanned: $scanned, updated: $updated, removed: $removed, '
      'skipped: ${skipped.length})';
}

/// A file read from disk, waiting to be parsed.
class _RawFile {
  const new(this.path, this.content, this.mtime, this.size, {this.folderPath});

  final String path;
  final String content;
  final int mtime;
  final int size;

  /// Set when this is a folder's `_meta.md` (or a folder without one).
  final String? folderPath;
}

/// Everything the index stores about one entry. Plain data so it can cross
/// isolates.
class _Parsed {
  new({
    required this.path,
    required this.kind,
    required this.entryId,
    required this.folder,
    required this.title,
    required this.mtime,
    required this.size,
  });

  final String path;
  final String kind;
  final String entryId;
  final String folder;
  final String title;
  final int mtime;
  final int size;
  String? icon;
  String? banner;
  String? avatar;
  String? shape;
  String? color;
  String? date;
  String? folderType;
  String? extra;
  final tags = <String>[];
  final props = <(String, String)>[];
  final edges = <(String toId, String source, String? dir, String? label)>[];
  final lineNodes = <String>[];
  String? ftsBody;
}

/// Keeps [IndexDb] in sync with the vault (`tech.md` §2).
class Indexer implements VaultChangeListener {
  new(this.db, this.storage);

  final IndexDb db;
  final VaultStorage storage;

  static const _batch = 250;

  /// Incremental pass: reparses files whose mtime/size changed and removes
  /// entries that no longer exist.
  Future<IndexStats> sync() async {
    final known = {
      for (final row in await db.select(db.entries).get())
        row.path: (row.mtime, row.size),
    };
    final all = await storage.list('', recursive: true);
    final present = <String>{};
    final pending = <({String path, String? folder, int mtime, int size})>[];

    final metaStats = {
      for (final e in all)
        if (!e.isDirectory && e.path.split('/').last == metaFileName)
          folderOf(e.path): e,
    };

    for (final entry in all) {
      if (_ignored(entry.path)) continue;
      if (entry.isDirectory) {
        present.add(entry.path);
        final meta = metaStats[entry.path];
        final mtime = meta?.modified.millisecondsSinceEpoch ?? 0;
        final size = meta?.size ?? 0;
        if (known[entry.path] != (mtime, size)) {
          pending.add((
            path: entry.path,
            folder: entry.path,
            mtime: mtime,
            size: size,
          ));
        }
        continue;
      }
      final kind = kindOfPath(entry.path);
      if (kind != VaultFileKind.note && kind != VaultFileKind.line) continue;
      present.add(entry.path);
      final stamp = (entry.modified.millisecondsSinceEpoch, entry.size);
      if (known[entry.path] != stamp) {
        pending.add((
          path: entry.path,
          folder: null,
          mtime: stamp.$1,
          size: stamp.$2,
        ));
      }
    }

    final skipped = <String>[];
    Future<String?> read(String path) async {
      try {
        return await storage.readText(path);
      } on Exception {
        skipped.add(path);
        return null;
      }
    }

    for (var i = 0; i < pending.length; i += _batch) {
      final slice = pending.sublist(i, (i + _batch).clamp(0, pending.length));
      final raws = <_RawFile>[];
      for (final p in slice) {
        if (p.folder != null) {
          final metaPath = '${p.folder}/$metaFileName';
          final content = metaStats.containsKey(p.folder)
              ? await read(metaPath) ?? ''
              : '';
          raws.add(
            _RawFile(metaPath, content, p.mtime, p.size, folderPath: p.folder),
          );
        } else {
          final content = await read(p.path);
          if (content == null) continue;
          raws.add(_RawFile(p.path, content, p.mtime, p.size));
        }
      }
      final parsed = await _parseInIsolate(raws);
      await _write(
        parsed,
        fresh: {
          for (final p in parsed)
            if (!known.containsKey(p.path)) p.path,
        },
      );
    }

    final removed = known.keys.where((p) => !present.contains(p)).toList();
    if (removed.isNotEmpty) {
      await db.transaction(() async {
        for (final path in removed) {
          await _deleteRows(path);
        }
      });
    }

    return IndexStats(
      scanned: present.length,
      updated: pending.length,
      removed: removed.length,
      skipped: skipped,
    );
  }

  /// Drops everything and indexes the vault from scratch.
  Future<IndexStats> rebuild() async {
    await db.transaction(() async {
      for (final table in db.allTables) {
        if (table.actualTableName == 'node_positions') continue;
        await db.customStatement('DELETE FROM ${table.actualTableName}');
      }
    });
    return await sync();
  }

  /// Reindexes a single note/Line file or a folder (after an app write).
  Future<void> indexPath(String path) async {
    final normalized = normalizeVaultPath(path);
    final name = normalized.split('/').last;
    final folderPath = name == metaFileName ? folderOf(normalized) : null;
    final stat = await storage.stat(normalized);

    if (folderPath != null || (stat?.isDirectory ?? false)) {
      final folder = folderPath ?? normalized;
      final metaPath = '$folder/$metaFileName';
      final metaStat = await storage.stat(metaPath);
      final content = metaStat == null ? '' : await storage.readText(metaPath);
      await _write([
        _parse(
          _RawFile(
            metaPath,
            content,
            metaStat?.modified.millisecondsSinceEpoch ?? 0,
            metaStat?.size ?? 0,
            folderPath: folder,
          ),
        ),
      ]);
      return;
    }

    if (stat == null) {
      await removePath(normalized);
      return;
    }
    final kind = kindOfPath(normalized);
    if (kind != VaultFileKind.note && kind != VaultFileKind.line) return;
    final content = await storage.readText(normalized);
    await _write([
      _parse(
        _RawFile(
          normalized,
          content,
          stat.modified.millisecondsSinceEpoch,
          stat.size,
        ),
      ),
    ]);
  }

  /// Removes an entry and, for folders, everything below it.
  Future<void> removePath(String path) async {
    final normalized = normalizeVaultPath(path);
    await db.transaction(() async {
      final below =
          await (db.select(
                db.entries,
                // Exact prefix: LIKE would treat '_' as a wildcard.
              )..where(
                (e) => e.path
                    .substr(1, normalized.length + 1)
                    .equals('$normalized/'),
              ))
              .get();
      for (final row in below) {
        await _deleteRows(row.path);
      }
      await _deleteRows(normalized);
    });
  }

  @override
  Future<void> changed(String path) => indexPath(path);

  @override
  Future<void> removed(String path) => removePath(path);

  static bool _ignored(String path) => path
      .split('/')
      .any((segment) => segment.startsWith('_') || segment.startsWith('.'));

  /// [fresh] lists paths known to be absent from the index (no delete needed).
  Future<void> _write(
    List<_Parsed> parsed, {
    Set<String> fresh = const {},
  }) async {
    await db.transaction(() async {
      for (final p in parsed) {
        if (!fresh.contains(p.path)) {
          await _deleteRows(p.path);
        }
        final rowid = await db
            .into(db.entries)
            .insert(
              EntriesCompanion.insert(
                path: p.path,
                kind: p.kind,
                entryId: p.entryId,
                folder: p.folder,
                title: p.title,
                icon: Value(p.icon),
                banner: Value(p.banner),
                avatar: Value(p.avatar),
                shape: Value(p.shape),
                color: Value(p.color),
                date: Value(p.date),
                folderType: Value(p.folderType),
                extra: Value(p.extra),
                mtime: p.mtime,
                size: p.size,
              ),
            );
        await db.batch((b) {
          b
            ..insertAll(db.tags, [
              for (final tag in p.tags.toSet())
                TagsCompanion.insert(path: p.path, tag: tag),
            ])
            ..insertAll(db.props, [
              for (final (key, value) in p.props)
                PropsCompanion.insert(path: p.path, key: key, value: value),
            ])
            ..insertAll(db.edges, [
              for (final (toId, source, dir, label) in p.edges)
                EdgesCompanion.insert(
                  fromPath: p.path,
                  toId: toId,
                  source: source,
                  dir: Value(dir),
                  label: Value(label),
                ),
            ])
            ..insertAll(db.lineItems, [
              for (var i = 0; i < p.lineNodes.length; i++)
                LineItemsCompanion.insert(
                  linePath: p.path,
                  ord: i,
                  noteId: p.lineNodes[i],
                ),
            ]);
        });
        if (p.ftsBody != null) {
          await db.customInsert(
            // FTS rows share the entry's rowid so deletes are O(log n).
            'INSERT INTO notes_fts(rowid, path, title, body) '
            'VALUES (?, ?, ?, ?)',
            variables: [
              Variable(rowid),
              Variable(p.path),
              Variable(p.title),
              Variable(p.ftsBody),
            ],
          );
        }
      }
    });
  }

  Future<void> _deleteRows(String path) async {
    // Before the entry row goes: the FTS row is found through its rowid
    // (filtering FTS5 on the UNINDEXED path column would scan the table).
    await db.customUpdate(
      'DELETE FROM notes_fts WHERE rowid IN '
      '(SELECT rowid FROM entries WHERE path = ?)',
      variables: [Variable(path)],
      updates: {},
    );
    await (db.delete(db.entries)..where((e) => e.path.equals(path))).go();
    await (db.delete(db.tags)..where((e) => e.path.equals(path))).go();
    await (db.delete(db.props)..where((e) => e.path.equals(path))).go();
    await (db.delete(db.edges)..where((e) => e.fromPath.equals(path))).go();
    await (db.delete(db.lineItems)..where((e) => e.linePath.equals(path))).go();
  }
}

/// Top-level so the isolate closure captures only [raws].
Future<List<_Parsed>> _parseInIsolate(List<_RawFile> raws) =>
    Isolate.run(() => [for (final raw in raws) _parse(raw)]);

String? _scalar(Object? value) => switch (value) {
  null => null,
  final String s => s,
  final num n => n.toString(),
  final bool b => b.toString(),
  _ => null,
};

_Parsed _parse(_RawFile raw) {
  MarkdownDocument doc;
  try {
    doc = Frontmatter.parse(raw.content);
  } on FrontmatterException {
    // Broken YAML: index the file with its body only, never fail the sync.
    doc = MarkdownDocument(data: const {}, body: raw.content);
  }

  if (raw.folderPath != null) {
    final folder = raw.folderPath!;
    final isRoot = !folder.contains('/');
    final meta = FolderCodec.decode(
      folder,
      doc,
      fallbackType: isRoot ? FolderType.space : FolderType.static,
    );
    return _Parsed(
        path: folder,
        kind: 'folder',
        entryId: folder.split('/').last,
        folder: folderOf(folder),
        title: meta.title,
        mtime: raw.mtime,
        size: raw.size,
      )
      ..icon = meta.icon
      ..banner = meta.banner
      ..folderType = meta.type.key
      ..extra = jsonEncode(_jsonSafe(doc.data))
      ..ftsBody = null;
  }

  if (kindOfPath(raw.path) == VaultFileKind.line) {
    final line = LineCodec.decode(raw.path, doc);
    return _Parsed(
        path: raw.path,
        kind: 'line',
        entryId: line.id,
        folder: line.folder,
        title: line.title,
        mtime: raw.mtime,
        size: raw.size,
      )
      ..color = line.color
      ..extra = jsonEncode(_jsonSafe(doc.data))
      ..lineNodes.addAll(line.mode == LineMode.manual ? line.nodes : const []);
  }

  final meta = NoteCodec.decode(raw.path, doc);
  final parsed =
      _Parsed(
          path: raw.path,
          kind: 'note',
          entryId: meta.id,
          folder: meta.folder,
          title: meta.title,
          mtime: raw.mtime,
          size: raw.size,
        )
        ..icon = meta.icon
        ..banner = meta.banner
        ..avatar = meta.avatar
        ..shape = meta.shape?.key
        ..color = meta.color
        ..date = meta.date
        ..ftsBody = doc.body
        ..tags.addAll(meta.tags);

  for (final entry in meta.properties.entries) {
    final value = entry.value;
    if (value is List<Object?>) {
      for (final item in value) {
        if (_scalar(item) case final s?) parsed.props.add((entry.key, s));
      }
    } else if (_scalar(value) case final s?) {
      parsed.props.add((entry.key, s));
    }
  }

  final seen = <String>{};
  for (final link in meta.links) {
    if (seen.add('canvas:${link.to}')) {
      parsed.edges.add((link.to, 'canvas', link.dir.key, link.label));
    }
  }
  for (final link in WikiLinks.extract(doc.body)) {
    if (seen.add('wiki:${link.target}')) {
      parsed.edges.add((link.target, 'wiki', null, null));
    }
  }
  return parsed;
}

Object? _jsonSafe(Object? value) => switch (value) {
  final Map<Object?, Object?> m => {
    for (final e in m.entries) e.key.toString(): _jsonSafe(e.value),
  },
  final List<Object?> l => [for (final v in l) _jsonSafe(v)],
  final String s => s,
  final num n => n,
  final bool b => b,
  null => null,
  _ => value.toString(),
};
