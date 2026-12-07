import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/data/index/index_queries.dart';
import 'package:lineable/domain/codecs.dart';
import 'package:lineable/domain/models.dart';

/// A Line with its notes in order.
typedef LineTimeline = ({LineDef def, List<NoteSummary> notes});

/// Live Line (by `.line.md` path): definition + resolved notes. Null when
/// the file is gone.
final StreamProviderFamily<LineTimeline?, String> lineProvider = StreamProvider
    .autoDispose
    .family<LineTimeline?, String>((ref, path) async* {
      keepAliveFor(ref);
      final service = await ref.watch(vaultServiceProvider.future);
      // Manual Lines reference notes anywhere; the Line's own folder bounds
      // auto Lines. Both are covered by the version stream below.
      yield* service.queries.watchLineVersion(path, folderOf(path)).asyncMap((
        _,
      ) async {
        if (!await service.storage.exists(path)) return null;
        final def = await service.repository.readLine(path);
        final ids = await service.queries.lineNodeIds(def);
        return (def: def, notes: await service.queries.notesByIds(ids));
      });
    });

/// Notes sorted by their `date` (undated last, keeping relative order).
List<NoteSummary> byDate(List<NoteSummary> notes) {
  final indexed = [for (var i = 0; i < notes.length; i++) (i, notes[i])]
    ..sort((a, b) {
      final da = a.$2.date;
      final db = b.$2.date;
      if (da == null && db == null) return a.$1.compareTo(b.$1);
      if (da == null) return 1;
      if (db == null) return -1;
      final c = da.compareTo(db);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  return [for (final e in indexed) e.$2];
}
