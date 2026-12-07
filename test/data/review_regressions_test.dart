import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/data/vault/memory_vault_storage.dart';
import 'package:lineable/data/vault_service.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/note/note_session.dart';

Future<VaultService> open(MemoryVaultStorage storage) =>
    VaultService.withStorage(
      storage: storage,
      executor: NativeDatabase.memory(),
    );

void main() {
  test('a note with broken YAML is edited and saved verbatim', () async {
    final storage = MemoryVaultStorage();
    await storage.writeText('quebrada.md', '---\ntitle: [oops\n---\nCorpo');
    final service = await open(storage);
    final note = await service.repository.readNote('quebrada.md');
    expect(note.broken, isTrue);

    final session = NoteSession(
      repository: service.repository,
      path: 'quebrada.md',
      note: note,
    );
    session.body.text = '---\ntitle: Consertada\n---\nCorpo novo';
    await session.flush();
    expect(session.saveError, isNull);
    expect(
      await storage.readText('quebrada.md'),
      '---\ntitle: Consertada\n---\nCorpo novo',
    );
    await expectLater(session.setTitle('x'), throwsException);
    session.dispose();
    await service.close();
  });

  test('renaming skips notes whose YAML is broken', () async {
    final storage = MemoryVaultStorage();
    final service = await open(storage);
    final path = await service.repository.createNote(folder: '', title: 'A');
    await storage.writeText('b.md', '---\nx: [\n---\nver [[a]]');
    await service.indexer.sync();
    final renamed = await service.repository.renameNoteId(path, 'alfa');
    expect(renamed, 'alfa.md');
    expect(await storage.readText('b.md'), contains('[[a]]'));
    await service.close();
  });

  test('closing with discard before delete keeps the note deleted', () async {
    final storage = MemoryVaultStorage();
    final service = await open(storage);
    final path = await service.repository.createNote(folder: '', title: 'Z');
    final session = NoteSession(
      repository: service.repository,
      path: path,
      note: await service.repository.readNote(path),
    );
    session.body.text = 'texto pendente';
    await session.close(discard: true);
    await service.repository.deleteEntry(path);
    session.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 600));
    expect(await storage.exists(path), isFalse);
    await service.close();
  });

  test('an unreadable file is skipped instead of failing the sync', () async {
    final storage = MemoryVaultStorage();
    await storage.writeText('ok.md', '---\ntitle: Ok\n---\n');
    await storage.writeBytes('ruim.md', [0xFF, 0xFE, 0xFD]);
    final service = await open(storage);
    final stats = await service.indexer.rebuild();
    expect(stats.skipped, contains('ruim.md'));
    expect(await service.queries.pathOfNote('ok'), 'ok.md');
    await service.close();
  });

  test('removing folder a_b does not touch sibling axb', () async {
    final storage = MemoryVaultStorage();
    final service = await open(storage);
    final repo = service.repository;
    final ab = await repo.createFolder(
      parent: '',
      type: FolderType.static,
      title: 'a_b',
    );
    final axb = await repo.createFolder(
      parent: '',
      type: FolderType.static,
      title: 'axb',
    );
    await repo.createNote(folder: ab, title: 'Um');
    await repo.createNote(folder: axb, title: 'Dois');
    await service.indexer.removePath(ab);
    expect(await service.queries.pathOfNote('dois'), '$axb/dois.md');
    expect(await service.queries.pathOfNote('um'), isNull);
    await service.close();
  });

  test('concurrent edits to one file are serialized', () async {
    final storage = MemoryVaultStorage();
    final service = await open(storage);
    final repo = service.repository;
    final path = await repo.createNote(folder: '', title: 'N');
    await Future.wait([
      repo.connect(path, const LinkRef(to: 'x')),
      repo.connect(path, const LinkRef(to: 'y')),
      repo.updateNote(path, body: 'corpo'),
    ]);
    final note = await repo.readNote(path);
    expect(note.meta.links.map((l) => l.to), ['x', 'y']);
    expect(note.body, 'corpo');
    await service.close();
  });

  test('search follows edits and deletes (fts keyed by rowid)', () async {
    final storage = MemoryVaultStorage();
    final service = await open(storage);
    final repo = service.repository;
    final a = await repo.createNote(folder: '', title: 'A', body: 'lanterna');
    final b = await repo.createNote(folder: '', title: 'B', body: 'lanterna');
    expect(await service.queries.search('lanterna'), hasLength(2));

    await repo.updateNote(a, body: 'dragão');
    expect((await service.queries.search('lanterna')).single.path, b);
    expect((await service.queries.search('dragao')).single.path, a);

    await repo.deleteEntry(b);
    expect(await service.queries.search('lanterna'), isEmpty);
    // A new note may reuse the freed rowid: no stale hits.
    await repo.createNote(folder: '', title: 'C', body: 'outro');
    expect(await service.queries.search('lanterna'), isEmpty);
    await service.close();
  });

  test('a Space graph ignores writes in other Spaces', () async {
    final storage = MemoryVaultStorage();
    final service = await open(storage);
    final repo = service.repository;
    final a = await repo.createSpace('A');
    final b = await repo.createSpace('B');
    await repo.createNote(folder: a, title: 'Um');
    var emissions = 0;
    final sub = service.queries.watchGraph(a).listen((_) => emissions++);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final initial = emissions;

    await repo.createNote(folder: b, title: 'Outro');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(emissions, initial, reason: 'write in B');

    await repo.createNote(folder: a, title: 'Dois');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(emissions, initial + 1, reason: 'write in A');
    await sub.cancel();
    await service.close();
  });
}
