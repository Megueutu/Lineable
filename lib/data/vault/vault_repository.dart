import 'dart:async';

import 'package:lineable/data/vault/vault_storage.dart';
import 'package:lineable/domain/codecs.dart';
import 'package:lineable/domain/frontmatter.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/domain/slug.dart';

/// A note with its body, as read from disk.
class LoadedNote {
  const new(this.meta, this.body, this.raw, {this.broken = false});

  final NoteMeta meta;
  final String body;

  /// Full file content (needed to apply format-preserving updates).
  final String raw;

  /// The frontmatter is invalid YAML: [body] is the whole raw file and the
  /// note must be saved verbatim ([VaultRepository.writeRaw]) until fixed.
  final bool broken;
}

/// Fast lookups the repository needs. The index implements it; without one
/// the repository falls back to scanning the vault ([ScanLookup]).
abstract interface class VaultLookup {
  Future<Set<String>> allNoteIds();

  /// Note paths whose `links:` or body reference [id].
  Future<List<String>> referencingPaths(String id);

  /// Line paths whose manual `nodes:` contain [id].
  Future<List<String>> linesContaining(String id);
}

/// Receives every path the repository wrote or removed, so the index can
/// follow along (`tech.md` §2).
abstract interface class VaultChangeListener {
  Future<void> changed(String path);

  Future<void> removed(String path);
}

/// High-level vault operations. Every write goes through here.
class VaultRepository {
  new(this.storage, {VaultLookup? lookup, this.listener})
    : lookup = lookup ?? ScanLookup(storage);

  final VaultStorage storage;
  final VaultLookup lookup;
  final VaultChangeListener? listener;

  Future<void> _changed(String path) async {
    await listener?.changed(path);
  }

  final _locks = <String, Future<void>>{};

  /// Runs [job] after any other locked job on [path] finished, so
  /// read-modify-write sequences on one file never interleave (editor saves,
  /// frontmatter edits, connections, deletes). Unrelated files run freely.
  Future<T> _locked<T>(String path, Future<T> Function() job) {
    final previous = _locks[path] ?? Future<void>.value();
    final result = previous.then((_) => job());
    final done = result.then<void>((_) {}, onError: (Object _) {});
    _locks[path] = done;
    unawaited(
      done.whenComplete(
        () => _locks.removeWhere((k, v) => k == path && identical(v, done)),
      ),
    );
    return result;
  }

  Future<void> _write(String path, String content) async {
    await storage.writeText(path, content);
    await _changed(path);
  }

  // ---------------------------------------------------------------- folders

  /// Creates a root Space. Returns its folder path.
  Future<String> createSpace(String title) =>
      createFolder(parent: '', type: FolderType.space, title: title);

  /// Creates a Space, Sub-space or Static folder under [parent].
  Future<String> createFolder({
    required String parent,
    required FolderType type,
    required String title,
  }) async {
    final siblings = {
      for (final entry in await storage.list(parent))
        if (entry.isDirectory) entry.path.split('/').last,
    };
    final name = uniqueId(slugify(title), siblings.contains);
    final path = parent.isEmpty ? name : '$parent/$name';
    await storage.createFolder(path);
    await _write(
      '$path/$metaFileName',
      Frontmatter.compose(
        FolderCodec.initialData(type: type, title: title),
        '',
      ),
    );
    return path;
  }

  Future<FolderMeta> readFolder(String path) async {
    final metaPath = path.isEmpty ? metaFileName : '$path/$metaFileName';
    final doc = await storage.exists(metaPath)
        ? Frontmatter.parse(await storage.readText(metaPath))
        : const MarkdownDocument(data: {}, body: '');
    return FolderCodec.decode(
      path,
      doc,
      fallbackType: path.contains('/') ? FolderType.static : FolderType.space,
    );
  }

  /// Updates a folder's `_meta.md` (format-preserving) and/or description.
  Future<void> updateFolder(
    String path, {
    Map<String, Object?> set = const {},
    Set<String> remove = const {},
    String? description,
  }) {
    final metaPath = '$path/$metaFileName';
    return _locked(metaPath, () async {
      var content = await storage.exists(metaPath)
          ? await storage.readText(metaPath)
          : '';
      content = _applyEdits(
        content,
        set: set,
        remove: remove,
        body: description,
      );
      await _write(metaPath, content);
    });
  }

  // ------------------------------------------------------------------ notes

  /// Creates a note in [folder] with a globally unique id. Returns its path.
  Future<String> createNote({
    required String folder,
    required String title,
    String body = '',
    List<String> tags = const [],
    List<LinkRef> links = const [],
  }) async {
    final ids = await lookup.allNoteIds();
    final id = uniqueId(slugify(title), ids.contains);
    final path = folder.isEmpty ? '$id$noteSuffix' : '$folder/$id$noteSuffix';
    await _write(
      path,
      Frontmatter.compose(
        NoteCodec.initialData(title: title, tags: tags, links: links),
        body,
      ),
    );
    return path;
  }

  Future<LoadedNote> readNote(String path) async {
    final raw = await storage.readText(path);
    try {
      final doc = Frontmatter.parse(raw);
      return LoadedNote(NoteCodec.decode(path, doc), doc.body, raw);
    } on FrontmatterException {
      final doc = MarkdownDocument(data: const {}, body: raw);
      return LoadedNote(NoteCodec.decode(path, doc), raw, raw, broken: true);
    }
  }

  /// Writes a note's full content verbatim (notes with broken frontmatter).
  Future<void> writeRaw(String path, String content) =>
      _locked(path, () => _write(path, content));

  /// Updates frontmatter keys (format-preserving) and optionally the body.
  Future<void> updateNote(
    String path, {
    Map<String, Object?> set = const {},
    Set<String> remove = const {},
    String? body,
  }) => _locked(
    path,
    () => _updateNote(path, set: set, remove: remove, body: body),
  );

  Future<void> _updateNote(
    String path, {
    Map<String, Object?> set = const {},
    Set<String> remove = const {},
    String? body,
  }) async {
    final content = await storage.readText(path);
    await _write(
      path,
      _applyEdits(content, set: set, remove: remove, body: body),
    );
  }

  static String _applyEdits(
    String content, {
    Map<String, Object?> set = const {},
    Set<String> remove = const {},
    String? body,
  }) {
    var out = content;
    if (set.isNotEmpty || remove.isNotEmpty) {
      out = Frontmatter.update(out, set: set, remove: remove);
    }
    if (body != null) {
      final doc = Frontmatter.parse(out);
      out = doc.rawYaml == null ? body : '---\n${doc.rawYaml}---\n$body';
    }
    return out;
  }

  /// Adds a canvas connection from [fromPath] described by [link] (idempotent).
  Future<void> connect(String fromPath, LinkRef link) =>
      _locked(fromPath, () async {
        final note = await readNote(fromPath);
        if (note.meta.id == link.to ||
            note.meta.links.any((l) => l.to == link.to)) {
          return;
        }
        await _updateNote(
          fromPath,
          set: {
            'links': NoteCodec.encodeLinks([...note.meta.links, link]),
          },
        );
      });

  Future<void> disconnect(String fromPath, String toId) => _locked(
    fromPath,
    () async {
      final note = await readNote(fromPath);
      final links = note.meta.links.where((l) => l.to != toId).toList();
      if (links.length == note.meta.links.length) return;
      await _updateNote(
        fromPath,
        set: links.isEmpty ? const {} : {'links': NoteCodec.encodeLinks(links)},
        remove: links.isEmpty ? const {'links'} : const {},
      );
    },
  );

  /// Moves a note to another folder (its id, and so every reference, stays).
  Future<String> moveNote(String path, String toFolder) async {
    final name = path.split('/').last;
    final newPath = toFolder.isEmpty ? name : '$toFolder/$name';
    if (newPath == path) return path;
    await storage.move(path, newPath);
    await listener?.removed(path);
    await _changed(newPath);
    return newPath;
  }

  /// Changes a note's id: renames the file and rewrites every reference
  /// (`links:`, `[[wikilinks]]`, Line `nodes:`). Returns the new path.
  Future<String> renameNoteId(String path, String newId) async {
    if (!isValidId(newId)) throw VaultException('invalid id: $newId');
    final oldId = idOfNotePath(path);
    if (oldId == newId) return path;
    if ((await lookup.allNoteIds()).contains(newId)) {
      throw VaultException('id already exists: $newId');
    }
    final referencing = await lookup.referencingPaths(oldId);
    final lines = await lookup.linesContaining(oldId);

    final folder = folderOf(path);
    final newPath = folder.isEmpty
        ? '$newId$noteSuffix'
        : '$folder/$newId$noteSuffix';
    await storage.move(path, newPath);
    await listener?.removed(path);
    await _changed(newPath);

    for (final ref in referencing) {
      await _rewriteNoteReferences(ref == path ? newPath : ref, oldId, newId);
    }
    for (final line in lines) {
      await _rewriteLineReferences(line, oldId, newId);
    }
    return newPath;
  }

  Future<void> _rewriteNoteReferences(
    String path,
    String from,
    String to,
  ) async {
    if (!await storage.exists(path)) return;
    final raw = await storage.readText(path);
    final MarkdownDocument doc;
    try {
      doc = Frontmatter.parse(raw);
    } on FrontmatterException {
      // Broken YAML: leave the file untouched rather than abort the rename.
      return;
    }
    final meta = NoteCodec.decode(path, doc);
    final newBody = WikiLinks.rename(doc.body, from, to);
    final linksChanged = meta.links.any((l) => l.to == from);
    if (newBody == doc.body && !linksChanged) return;

    final links = [
      for (final l in meta.links)
        if (l.to == from) l.copyWith(to: to) else l,
    ];
    await _write(
      path,
      _applyEdits(
        raw,
        set: linksChanged ? {'links': NoteCodec.encodeLinks(links)} : const {},
        body: newBody == doc.body ? null : newBody,
      ),
    );
  }

  Future<void> _rewriteLineReferences(
    String path,
    String from,
    String to,
  ) async {
    if (!await storage.exists(path)) return;
    final raw = await storage.readText(path);
    final line = LineCodec.decode(path, Frontmatter.parse(raw));
    if (!line.nodes.contains(from)) return;
    await _write(
      path,
      Frontmatter.update(
        raw,
        set: {
          'nodes': [
            for (final n in line.nodes)
              if (n == from) to else n,
          ],
        },
      ),
    );
  }

  /// Deletes a note, Line or folder (recursively).
  Future<void> deleteEntry(String path) => _locked(path, () async {
    await storage.delete(path);
    await listener?.removed(path);
  });

  /// Folder (hidden from listing and the index) that holds trashed entries.
  static const trashFolder = '.trash';

  /// Moves a note, Line or folder into [trashFolder] instead of deleting it,
  /// so the action can be undone with [restoreEntry]. Returns the trash path.
  Future<String> trashEntry(String path) => _locked(path, () async {
    final normalized = normalizeVaultPath(path);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final target = '$trashFolder/$stamp/$normalized';
    await storage.move(normalized, target);
    await listener?.removed(normalized);
    return target;
  });

  /// Puts an entry trashed by [trashEntry] back at [originalPath].
  Future<void> restoreEntry(String trashPath, String originalPath) =>
      _locked(originalPath, () async {
        final normalized = normalizeVaultPath(originalPath);
        await storage.move(trashPath, normalized);
        await _changed(normalized);
        if ((await storage.stat(normalized))?.isDirectory ?? false) {
          // Index the whole subtree: a folder event only covers its meta.
          for (final entry in await storage.list(normalized, recursive: true)) {
            await _changed(entry.path);
          }
        }
      });

  /// Permanently removes everything in [trashFolder].
  Future<void> emptyTrash() async {
    if (await storage.exists(trashFolder)) await storage.delete(trashFolder);
  }

  // ------------------------------------------------------------------ lines

  Future<String> createLine({
    required String folder,
    required String title,
    String? color,
    LineMode mode = LineMode.manual,
    List<String> nodes = const [],
    Map<String, Object?> filter = const {},
    String sort = 'manual',
  }) async {
    final siblings = {
      for (final entry in await storage.list(folder))
        if (kindOfPath(entry.path) == VaultFileKind.line)
          idOfNotePath(entry.path),
    };
    final id = uniqueId(slugify(title), siblings.contains);
    final path = folder.isEmpty ? '$id$lineSuffix' : '$folder/$id$lineSuffix';
    final data = LineCodec.initialData(
      title: title,
      color: color,
      mode: mode,
      nodes: nodes,
    );
    if (filter.isNotEmpty) data['filter'] = filter;
    data['sort'] = sort;
    await _write(path, Frontmatter.compose(data, ''));
    return path;
  }

  Future<LineDef> readLine(String path) async =>
      LineCodec.decode(path, Frontmatter.parse(await storage.readText(path)));

  Future<void> updateLine(String path, {Map<String, Object?> set = const {}}) =>
      _locked(path, () async {
        final raw = await storage.readText(path);
        await _write(path, Frontmatter.update(raw, set: set));
      });

  Future<void> setLineNodes(String path, List<String> nodes) =>
      updateLine(path, set: {'nodes': nodes});

  /// Appends a note to a manual Line, re-reading the file under the lock so
  /// concurrent edits are not lost. No-op if it is already there.
  Future<void> addToLine(String path, String noteId) => _locked(path, () async {
    final raw = await storage.readText(path);
    final line = LineCodec.decode(path, Frontmatter.parse(raw));
    if (line.nodes.contains(noteId)) return;
    await _write(
      path,
      Frontmatter.update(
        raw,
        set: {
          'nodes': [...line.nodes, noteId],
        },
      ),
    );
  });

  // ----------------------------------------------------------------- assets

  /// Copies an image into `_assets/` and returns its vault path.
  Future<String> importAsset(String name, List<int> bytes) async {
    final dot = name.lastIndexOf('.');
    final ext = dot < 0 ? '' : name.substring(dot).toLowerCase();
    final stem = slugify(dot < 0 ? name : name.substring(0, dot));
    final existing = {
      for (final e in await storage.list('_assets')) e.path.split('/').last,
    };
    final file = uniqueId(stem, (c) => existing.contains('$c$ext'));
    final path = '_assets/$file$ext';
    await storage.writeBytes(path, bytes);
    return path;
  }
}

/// [VaultLookup] that scans every file. Used before the index exists and in
/// tests.
class ScanLookup implements VaultLookup {
  const new(this.storage);

  final VaultStorage storage;

  @override
  Future<Set<String>> allNoteIds() async => {
    for (final entry in await storage.list('', recursive: true))
      if (!entry.isDirectory && kindOfPath(entry.path) == VaultFileKind.note)
        idOfNotePath(entry.path),
  };

  @override
  Future<List<String>> referencingPaths(String id) async => [
    for (final entry in await storage.list('', recursive: true))
      if (!entry.isDirectory && kindOfPath(entry.path) == VaultFileKind.note)
        entry.path,
  ];

  @override
  Future<List<String>> linesContaining(String id) async => [
    for (final entry in await storage.list('', recursive: true))
      if (!entry.isDirectory && kindOfPath(entry.path) == VaultFileKind.line)
        entry.path,
  ];
}
