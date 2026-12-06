import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/data/vault/file_vault_storage.dart';
import 'package:lineable/data/vault/vault_repository.dart';
import 'package:lineable/features/note/note_session.dart';

void main() {
  late FileVaultStorage storage;
  late VaultRepository repo;
  late String path;

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('lineable_session_');
    addTearDown(() => dir.delete(recursive: true));
    storage = FileVaultStorage(dir);
    repo = VaultRepository(storage);
    path = await repo.createNote(folder: '', title: 'Pequim', body: 'Oi');
  });

  test('saves the body after the debounce, once', () async {
    final session = NoteSession(
      repository: repo,
      path: path,
      note: await repo.readNote(path),
      debounce: const Duration(milliseconds: 20),
    );
    session.body.text = 'Oi\n\n## Roteiro';
    session.body.text = 'Oi\n\n## Roteiro\n- [[ano-novo]]';
    expect(session.hasPendingChanges, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final saved = await storage.readText(path);
    expect(saved, contains('title: Pequim'));
    expect(saved, endsWith('- [[ano-novo]]'));
    expect(session.hasPendingChanges, isFalse);
    session.dispose();
  });

  test('frontmatter edits keep the body and reload meta', () async {
    final session = NoteSession(
      repository: repo,
      path: path,
      note: await repo.readNote(path),
    );
    await session.setTitle('Pequim 2026');
    await session.addTag('china');
    await session.addTag('#viagem');
    await session.setProperty('nota', 5);
    expect(session.meta.title, 'Pequim 2026');
    expect(session.meta.tags, ['china', 'viagem']);
    expect(session.meta.properties['nota'], 5);
    await session.removeTag('china');
    await session.removeProperty('nota');
    expect(session.meta.tags, ['viagem']);
    expect(session.meta.properties.containsKey('nota'), isFalse);
    expect(await storage.readText(path), endsWith('Oi'));
    session.dispose();
  });

  test('dispose flushes pending text', () async {
    final session = NoteSession(
      repository: repo,
      path: path,
      note: await repo.readNote(path),
    );
    session.body.text = 'Mudou';
    session.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(await storage.readText(path), endsWith('Mudou'));
  });
}
