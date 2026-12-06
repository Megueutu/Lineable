import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/data/vault/file_vault_storage.dart';
import 'package:lineable/data/vault/vault_repository.dart';
import 'package:lineable/data/vault/vault_storage.dart';
import 'package:lineable/domain/models.dart';

void main() {
  late Directory dir;
  late FileVaultStorage storage;
  late VaultRepository repo;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('repo_test_');
    storage = FileVaultStorage(dir);
    repo = VaultRepository(storage);
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('creates a space with _meta.md', () async {
    final path = await repo.createSpace('Viagem 2026');
    expect(path, 'viagem-2026');
    final meta = await repo.readFolder(path);
    expect(meta.type, FolderType.space);
    expect(meta.title, 'Viagem 2026');
  });

  test('folder names are unique among siblings', () async {
    await repo.createSpace('Estudos');
    expect(await repo.createSpace('Estudos'), 'estudos-2');
  });

  test('note ids are unique across the whole vault', () async {
    final a = await repo.createSpace('A');
    final b = await repo.createSpace('B');
    final first = await repo.createNote(folder: a, title: 'Ideia');
    final second = await repo.createNote(folder: b, title: 'Ideia');
    expect(first, 'a/ideia.md');
    expect(second, 'b/ideia-2.md');
  });

  test('reads and updates notes preserving the rest', () async {
    final space = await repo.createSpace('S');
    final path = await repo.createNote(
      folder: space,
      title: 'Nota',
      body: 'corpo\n',
    );
    await repo.updateNote(path, set: {'status': 'lendo'});
    await repo.updateNote(path, body: 'novo corpo\n');
    final note = await repo.readNote(path);
    expect(note.meta.title, 'Nota');
    expect(note.meta.properties['status'], 'lendo');
    expect(note.body, 'novo corpo\n');
  });

  test('connect and disconnect are idempotent', () async {
    final s = await repo.createSpace('S');
    final a = await repo.createNote(folder: s, title: 'A');
    await repo.createNote(folder: s, title: 'B');
    await repo.connect(a, const LinkRef(to: 'b'));
    await repo.connect(a, const LinkRef(to: 'b'));
    expect((await repo.readNote(a)).meta.links, [const LinkRef(to: 'b')]);
    await repo.disconnect(a, 'b');
    expect((await repo.readNote(a)).meta.links, isEmpty);
  });

  test('renaming an id rewrites links, wikilinks and lines', () async {
    final s = await repo.createSpace('S');
    final target = await repo.createNote(folder: s, title: 'Alvo');
    final source = await repo.createNote(
      folder: s,
      title: 'Fonte',
      body: 'Veja [[alvo|Alvo]] e [[alvo#topo]].\n',
      links: const [LinkRef(to: 'alvo', label: 'cita')],
    );
    final line = await repo.createLine(
      folder: s,
      title: 'Trilha',
      nodes: ['fonte', 'alvo'],
    );

    final newPath = await repo.renameNoteId(target, 'destino');

    expect(newPath, 's/destino.md');
    expect(await storage.exists(target), isFalse);
    final src = await repo.readNote(source);
    expect(src.body, 'Veja [[destino|Alvo]] e [[destino#topo]].\n');
    expect(src.meta.links, [const LinkRef(to: 'destino', label: 'cita')]);
    expect((await repo.readLine(line)).nodes, ['fonte', 'destino']);
  });

  test('renaming rejects invalid or taken ids', () async {
    final s = await repo.createSpace('S');
    final a = await repo.createNote(folder: s, title: 'A');
    await repo.createNote(folder: s, title: 'B');
    expect(
      () => repo.renameNoteId(a, 'B maiúsculo'),
      throwsA(isA<VaultException>()),
    );
    expect(() => repo.renameNoteId(a, 'b'), throwsA(isA<VaultException>()));
  });

  test('creates lines with unique ids per folder', () async {
    final s = await repo.createSpace('S');
    final first = await repo.createLine(
      folder: s,
      title: 'Viagem',
      color: '#E5484D',
    );
    final second = await repo.createLine(folder: s, title: 'Viagem');
    expect(first, 's/viagem.line.md');
    expect(second, 's/viagem-2.line.md');
    final line = await repo.readLine(first);
    expect(line.color, '#E5484D');
    expect(line.mode, LineMode.manual);
  });
}
