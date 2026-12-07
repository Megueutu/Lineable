import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:lineable/data/index/index_db.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/data/index/indexer.dart';
import 'package:lineable/data/vault/file_vault_storage.dart';
import 'package:lineable/data/vault/vault_repository.dart';
import 'package:lineable/data/vault/vault_storage.dart';

/// Indexing progress shown by the UI.
class IndexState {
  const new({this.syncing = false, this.last, this.error});

  final bool syncing;

  /// Result of the last finished pass (skipped files, counts).
  final IndexStats? last;
  final Object? error;
}

/// Wires storage, index and repository together.
class VaultService {
  new _(this.storage, this.db)
    : indexer = Indexer(db, storage),
      queries = IndexQueries(db) {
    repository = VaultRepository(storage, lookup: queries, listener: indexer);
  }

  /// Opens a vault in [root] with an index backed by [executor].
  ///
  /// With [waitForSync] false the service is returned as soon as the index
  /// is open: screens render the existing (possibly stale) index while the
  /// vault is rescanned in the background (`tech.md` §2).
  static Future<VaultService> open({
    required Directory root,
    required QueryExecutor executor,
    bool waitForSync = true,
  }) async {
    await root.create(recursive: true);
    return await withStorage(
      storage: FileVaultStorage(root),
      executor: executor,
      waitForSync: waitForSync,
    );
  }

  /// Opens a vault over any [VaultStorage] (in-memory in widget tests).
  static Future<VaultService> withStorage({
    required VaultStorage storage,
    required QueryExecutor executor,
    bool waitForSync = true,
  }) async {
    final service = VaultService._(storage, IndexDb(executor));
    final sync = service.sync();
    if (waitForSync) {
      await sync;
    } else {
      unawaited(sync.then<void>((_) {}, onError: (Object _) {}));
    }
    return service;
  }

  final VaultStorage storage;
  final IndexDb db;
  final Indexer indexer;
  final IndexQueries queries;
  late final VaultRepository repository;

  final _states = StreamController<IndexState>.broadcast();
  IndexState _state = const IndexState();

  /// Current indexing state and its changes.
  IndexState get state => _state;
  Stream<IndexState> get states => _states.stream;

  void _emit(IndexState state) {
    _state = state;
    if (!_states.isClosed) _states.add(state);
  }

  /// Incremental pass, reporting progress through [states].
  Future<IndexStats> sync() => _run(indexer.sync);

  /// Full rebuild ("Reconstruir índice").
  Future<IndexStats> rebuild() => _run(indexer.rebuild);

  Future<IndexStats> _run(Future<IndexStats> Function() pass) async {
    _emit(IndexState(syncing: true, last: _state.last));
    try {
      final stats = await pass();
      _emit(IndexState(last: stats));
      return stats;
    } on Object catch (e) {
      _emit(IndexState(last: _state.last, error: e));
      rethrow;
    }
  }

  Future<void> close() async {
    await _states.close();
    await db.close();
  }
}
