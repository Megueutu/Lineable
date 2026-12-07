import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/data/vault/memory_vault_storage.dart';
import 'package:lineable/data/vault_service.dart';
import 'package:lineable/domain/codecs.dart';
import 'package:lineable/domain/models.dart';

void main() {
  late VaultService service;

  setUp(() async {
    service = await VaultService.withStorage(
      storage: MemoryVaultStorage(),
      executor: NativeDatabase.memory(),
    );
  });

  tearDown(() => service.close());

  test('trashing a note hides it and restoring brings it back', () async {
    final repo = service.repository;
    final path = await repo.createNote(folder: '', title: 'Ideia');
    await service.sync();
    final trashed = await repo.trashEntry(path);

    expect(await service.storage.exists(path), isFalse);
    expect(await service.storage.exists(trashed), isTrue);
    expect(await service.queries.notesByIds([idOfNotePath(path)]), isEmpty);

    await repo.restoreEntry(trashed, path);
    expect(await service.storage.exists(path), isTrue);
    expect(
      await service.queries.notesByIds([idOfNotePath(path)]),
      hasLength(1),
    );
  });

  test('restoring a folder re-indexes everything inside it', () async {
    final repo = service.repository;
    await repo.createFolder(
      parent: '',
      type: FolderType.static,
      title: 'Projetos',
    );
    final note = await repo.createNote(folder: 'projetos', title: 'Plano');
    final trashed = await repo.trashEntry('projetos');
    expect(await service.queries.notesByIds(['plano']), isEmpty);

    await repo.restoreEntry(trashed, 'projetos');
    expect(await service.storage.exists(note), isTrue);
    expect(await service.queries.notesByIds(['plano']), hasLength(1));
  });

  test('the trash is never indexed and can be emptied', () async {
    final repo = service.repository;
    final path = await repo.createNote(folder: '', title: 'Velha');
    await repo.trashEntry(path);
    final stats = await service.rebuild();
    expect(stats.scanned, 0);
    await repo.emptyTrash();
    expect(await service.storage.exists('.trash'), isFalse);
  });
}
