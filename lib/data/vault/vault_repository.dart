import 'package:lineable/data/vault/vault_storage.dart';
import 'package:lineable/domain/codecs.dart';
import 'package:lineable/domain/frontmatter.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/domain/slug.dart';

/// A note with its body, as read from disk.
class LoadedNote {
  const new(this.meta, this.body, this.raw);

  final NoteMeta meta;
  final String body;

  /// Full file content (needed to apply format-preserving updates).
  final String raw;
}

/// High-level vault operations. Every write goes through here (`tech.md` §2).
///
/// Phase 1 scans the vault to find ids and references; phase 2 replaces those
/// lookups with the index.
class VaultRepository {
  new(this.storage);

  final VaultStorage storage;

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
    await storage.writeText(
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
    return FolderCodec.decode(path, doc);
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
    final ids = await allIds();
    final id = uniqueId(slugify(title), ids.contains);
    final path = folder.isEmpty ? '$id$noteSuffix' : '$folder/$id$noteSuffix';
    await storage.writeText(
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
    final doc = Frontmatter.parse(raw);
    return LoadedNote(NoteCodec.decode(path, doc), doc.body, raw);
  }

  /// Updates frontmatter keys (format-preserving) and optionally the body.
  Future<void> updateNote(
    String path, {
    Map<String, Object?> set = const {},
    Set<String> remove = const {},
    String? body,
  }) async {
    var content = await storage.readText(path);
    if (set.isNotEmpty || remove.isNotEmpty) {
      content = Frontmatter.update(content, set: set, remove: remove);
    }
    if (body != null) {
      final doc = Frontmatter.parse(content);
      content = doc.rawYaml == null ? body : '---\n${doc.rawYaml}---\n$body';
    }
    await storage.writeText(path, content);
  }

  /// Adds a canvas connection from [fromPath] described by [link] (idempotent).
  Future<void> connect(String fromPath, LinkRef link) async {
    final note = await readNote(fromPath);
    if (note.meta.links.any((l) => l.to == link.to)) return;
    await updateNote(
      fromPath,
      set: {
        'links': NoteCodec.encodeLinks([...note.meta.links, link]),
      },
    );
  }

  Future<void> disconnect(String fromPath, String toId) async {
    final note = await readNote(fromPath);
    final links = note.meta.links.where((l) => l.to != toId).toList();
    if (links.length == note.meta.links.length) return;
    await updateNote(
      fromPath,
      set: links.isEmpty ? const {} : {'links': NoteCodec.encodeLinks(links)},
      remove: links.isEmpty ? const {'links'} : const {},
    );
  }

  /// Changes a note's id: renames the file and rewrites every reference
  /// (`links:`, `[[wikilinks]]`, Line `nodes:`). Returns the new path.
  Future<String> renameNoteId(String path, String newId) async {
    if (!isValidId(newId)) throw VaultException('invalid id: $newId');
    final oldId = idOfNotePath(path);
    if (oldId == newId) return path;
    if ((await allIds()).contains(newId)) {
      throw VaultException('id already exists: $newId');
    }

    final folder = folderOf(path);
    final newPath = folder.isEmpty
        ? '$newId$noteSuffix'
        : '$folder/$newId$noteSuffix';
    await storage.move(path, newPath);

    for (final entry in await storage.list('', recursive: true)) {
      if (entry.isDirectory) continue;
      switch (kindOfPath(entry.path)) {
        case VaultFileKind.note:
          await _rewriteNoteReferences(entry.path, oldId, newId);
        case VaultFileKind.line:
          await _rewriteLineReferences(entry.path, oldId, newId);
        case VaultFileKind.folderMeta || VaultFileKind.other:
          break;
      }
    }
    return newPath;
  }

  Future<void> _rewriteNoteReferences(
    String path,
    String from,
    String to,
  ) async {
    final raw = await storage.readText(path);
    final doc = Frontmatter.parse(raw);
    final meta = NoteCodec.decode(path, doc);
    final newBody = WikiLinks.rename(doc.body, from, to);
    final linksChanged = meta.links.any((l) => l.to == from);
    if (newBody == doc.body && !linksChanged) return;

    var content = raw;
    if (linksChanged) {
      final links = [
        for (final l in meta.links)
          if (l.to == from) l.copyWith(to: to) else l,
      ];
      content = Frontmatter.update(
        content,
        set: {'links': NoteCodec.encodeLinks(links)},
      );
    }
    if (newBody != doc.body) {
      final updated = Frontmatter.parse(content);
      content = updated.rawYaml == null
          ? newBody
          : '---\n${updated.rawYaml}---\n$newBody';
    }
    await storage.writeText(path, content);
  }

  Future<void> _rewriteLineReferences(
    String path,
    String from,
    String to,
  ) async {
    final raw = await storage.readText(path);
    final line = LineCodec.decode(path, Frontmatter.parse(raw));
    if (!line.nodes.contains(from)) return;
    final nodes = [
      for (final n in line.nodes)
        if (n == from) to else n,
    ];
    await storage.writeText(
      path,
      Frontmatter.update(raw, set: {'nodes': nodes}),
    );
  }

  Future<void> deleteEntry(String path) => storage.delete(path);

  // ------------------------------------------------------------------ lines

  Future<String> createLine({
    required String folder,
    required String title,
    String? color,
    LineMode mode = LineMode.manual,
    List<String> nodes = const [],
  }) async {
    final siblings = {
      for (final entry in await storage.list(folder))
        if (kindOfPath(entry.path) == VaultFileKind.line)
          idOfNotePath(entry.path),
    };
    final id = uniqueId(slugify(title), siblings.contains);
    final path = folder.isEmpty ? '$id$lineSuffix' : '$folder/$id$lineSuffix';
    await storage.writeText(
      path,
      Frontmatter.compose(
        LineCodec.initialData(
          title: title,
          color: color,
          mode: mode,
          nodes: nodes,
        ),
        '',
      ),
    );
    return path;
  }

  Future<LineDef> readLine(String path) async =>
      LineCodec.decode(path, Frontmatter.parse(await storage.readText(path)));

  Future<void> setLineNodes(String path, List<String> nodes) async {
    final raw = await storage.readText(path);
    await storage.writeText(
      path,
      Frontmatter.update(raw, set: {'nodes': nodes}),
    );
  }

  // ------------------------------------------------------------------ query

  /// All note ids in the vault (ids are global).
  Future<Set<String>> allIds() async => {
    for (final entry in await storage.list('', recursive: true))
      if (!entry.isDirectory && kindOfPath(entry.path) == VaultFileKind.note)
        idOfNotePath(entry.path),
  };
}
