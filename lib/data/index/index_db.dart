/// Disposable SQLite index over the vault (`tech.md` §5). Never edited
/// directly: rebuilt from the `.md` files whenever needed.
library;

import 'package:drift/drift.dart';

part 'index_db.g.dart';

/// Every indexed vault file or folder.
@DataClassName('EntryRow')
class Entries extends Table {
  /// Vault-relative path (folders without trailing slash).
  TextColumn get path => text()();

  /// `note`, `line` or `folder`.
  TextColumn get kind => text()();

  /// Note/Line id (file stem) or folder name.
  TextColumn get entryId => text().named('entry_id')();

  /// Parent folder path ('' for root).
  TextColumn get folder => text()();
  TextColumn get title => text()();
  TextColumn get icon => text().nullable()();
  TextColumn get banner => text().nullable()();
  TextColumn get avatar => text().nullable()();
  TextColumn get shape => text().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get date => text().nullable()();

  /// Folders: `space`, `subspace` or `static`.
  TextColumn get folderType => text().named('folder_type').nullable()();

  /// Raw frontmatter of folders and lines, JSON-encoded (theme, shapes,
  /// filters…), decoded on demand.
  TextColumn get extra => text().nullable()();
  IntColumn get mtime => integer()();
  IntColumn get size => integer()();

  @override
  Set<Column<Object>> get primaryKey => {path};
}

class Tags extends Table {
  TextColumn get path => text()();
  TextColumn get tag => text()();

  @override
  Set<Column<Object>> get primaryKey => {path, tag};
}

class Props extends Table {
  TextColumn get path => text()();
  TextColumn get key => text()();

  /// Scalar values as text; lists produce one row per item.
  TextColumn get value => text()();
}

/// Connections. `fromPath` is the source note file; `toId` the target id
/// (may not exist: dangling links are kept so they resolve once created).
class Edges extends Table {
  TextColumn get fromPath => text().named('from_path')();
  TextColumn get toId => text().named('to_id')();

  /// `wiki` (from the body) or `canvas` (from `links:`).
  TextColumn get source => text()();
  TextColumn get dir => text().nullable()();
  TextColumn get label => text().nullable()();
}

class LineItems extends Table {
  TextColumn get linePath => text().named('line_path')();
  IntColumn get ord => integer()();
  TextColumn get noteId => text().named('note_id')();

  @override
  Set<Column<Object>> get primaryKey => {linePath, ord};
}

/// Warm-start cache for graph positions (`tech.md` §3.3). Not in the vault.
class NodePositions extends Table {
  TextColumn get spacePath => text().named('space_path')();
  TextColumn get nodeKey => text().named('node_key')();
  RealColumn get x => real()();
  RealColumn get y => real()();

  @override
  Set<Column<Object>> get primaryKey => {spacePath, nodeKey};
}

@DriftDatabase(
  tables: [Entries, Tags, Props, Edges, LineItems, NodePositions],
  include: {'fts.drift'},
)
class IndexDb extends _$IndexDb {
  new(super.e);

  /// Bump to force a rebuild: the index is a cache, so migrations simply drop
  /// and recreate everything (the indexer then rescans the vault).
  @override
  // 2: FTS rows keyed by the entry rowid.
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createIndexes();
    },
    onUpgrade: (m, from, to) async {
      for (final table in allTables) {
        await m.deleteTable(table.actualTableName);
      }
      await m.createAll();
      await _createIndexes();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA journal_mode = WAL');
      await customStatement('PRAGMA synchronous = NORMAL');
      await customStatement('PRAGMA foreign_keys = OFF');
    },
  );

  Future<void> _createIndexes() async {
    const statements = [
      'CREATE INDEX IF NOT EXISTS idx_entries_folder ON entries(folder)',
      'CREATE INDEX IF NOT EXISTS idx_entries_kind_id ON entries(kind, entry_id)',
      'CREATE INDEX IF NOT EXISTS idx_entries_mtime ON entries(kind, mtime DESC)',
      'CREATE INDEX IF NOT EXISTS idx_tags_tag ON tags(tag)',
      'CREATE INDEX IF NOT EXISTS idx_props_kv ON props(key, value)',
      'CREATE INDEX IF NOT EXISTS idx_props_path ON props(path)',
      'CREATE INDEX IF NOT EXISTS idx_edges_from ON edges(from_path)',
      'CREATE INDEX IF NOT EXISTS idx_edges_to ON edges(to_id)',
    ];
    for (final sql in statements) {
      await customStatement(sql);
    }
  }
}
