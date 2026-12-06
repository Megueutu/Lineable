import 'dart:io';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/data/vault_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Opens the vault (`<documents>/Lineable`) with its index in the app support
/// directory. The index is disposable: it is rebuilt from the `.md` files.
///
/// Tests override this with an in-memory executor and a temp directory.
final vaultServiceProvider = FutureProvider<VaultService>((ref) async {
  final documents = await getApplicationDocumentsDirectory();
  final service = await VaultService.open(
    root: Directory(p.join(documents.path, 'Lineable')),
    executor: driftDatabase(
      name: 'lineable_index',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    ),
  );
  ref.onDispose(service.close);
  return service;
});

Stream<T> _fromQueries<T>(
  Ref ref,
  Stream<T> Function(IndexQueries queries) select,
) async* {
  final service = await ref.watch(vaultServiceProvider.future);
  yield* select(service.queries);
}

final spacesProvider = StreamProvider<List<SpaceSummary>>(
  (ref) => _fromQueries(ref, (q) => q.watchSpaces()),
);

/// Filters of the home notes list.
enum NoteFilter {
  recent('Recentes'),
  loose('Soltas'),
  pinned('Fixadas');

  new(this.label);
  final String label;
}

final StreamProviderFamily<List<NoteSummary>, NoteFilter> homeNotesProvider =
    StreamProvider.family<List<NoteSummary>, NoteFilter>(
      (ref, filter) => _fromQueries(
        ref,
        (q) => switch (filter) {
          NoteFilter.recent => q.watchRecentNotes(),
          NoteFilter.loose => q.watchLooseNotes(),
          NoteFilter.pinned => q.watchPinnedNotes(),
        },
      ),
    );

/// Full-text search; an empty query yields no results.
final FutureProviderFamily<List<NoteSummary>, String> searchProvider =
    FutureProvider.family<List<NoteSummary>, String>((ref, query) async {
      if (query.trim().isEmpty) return const [];
      final service = await ref.watch(vaultServiceProvider.future);
      return await service.queries.search(query);
    });

/// Notes linked from and to the note at a path (`relation` is the edge label
/// or `menciona` / `backlink`).
final StreamProviderFamily<List<({NoteSummary note, String relation})>, String>
connectionsProvider =
    StreamProvider.family<List<({NoteSummary note, String relation})>, String>(
      (ref, path) => _fromQueries(ref, (q) => q.watchConnections(path)),
    );
