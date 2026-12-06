import 'dart:io';

import 'package:drift/drift.dart';
import 'package:lineable/data/index/index_db.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/data/index/indexer.dart';
import 'package:lineable/data/vault/file_vault_storage.dart';
import 'package:lineable/data/vault/vault_repository.dart';
import 'package:lineable/data/vault/vault_storage.dart';

/// Wires storage, index and repository together.
class VaultService {
  new _(this.storage, this.db)
    : indexer = Indexer(db, storage),
      queries = IndexQueries(db) {
    repository = VaultRepository(storage, lookup: queries, listener: indexer);
  }

  /// Opens a vault in [root] with an index backed by [executor].
  static Future<VaultService> open({
    required Directory root,
    required QueryExecutor executor,
  }) async {
    await root.create(recursive: true);
    final service = VaultService._(FileVaultStorage(root), IndexDb(executor));
    await service.indexer.sync();
    return service;
  }

  final VaultStorage storage;
  final IndexDb db;
  final Indexer indexer;
  final IndexQueries queries;
  late final VaultRepository repository;

  Future<void> close() => db.close();
}
