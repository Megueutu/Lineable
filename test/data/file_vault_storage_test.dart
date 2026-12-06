import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/data/vault/file_vault_storage.dart';
import 'package:lineable/data/vault/vault_storage.dart';

void main() {
  late Directory dir;
  late FileVaultStorage vault;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('vault_test_');
    vault = FileVaultStorage(dir);
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('writes and reads text, creating folders', () async {
    await vault.writeText('viagem/ano-novo.md', 'olá');
    expect(await vault.readText('viagem/ano-novo.md'), 'olá');
    expect(await vault.exists('viagem'), isTrue);
  });

  test('overwrite leaves no temp files behind', () async {
    await vault.writeText('a.md', '1');
    await vault.writeText('a.md', '2');
    expect(await vault.readText('a.md'), '2');
    expect(
      dir.listSync().map((e) => e.path).where((p) => p.endsWith('.tmp')),
      isEmpty,
    );
  });

  test('lists recursively, skipping hidden entries', () async {
    await vault.writeText('s/_meta.md', '');
    await vault.writeText('s/n.md', '');
    await vault.writeText('.lineable/cache', '');
    final paths = (await vault.list(
      '',
      recursive: true,
    )).map((e) => e.path).toList();
    expect(paths, ['s', 's/_meta.md', 's/n.md']);
  });

  test('moves files and refuses to overwrite', () async {
    await vault.writeText('a.md', 'x');
    await vault.writeText('b.md', 'y');
    await vault.move('a.md', 'pasta/c.md');
    expect(await vault.readText('pasta/c.md'), 'x');
    expect(
      () => vault.move('b.md', 'pasta/c.md'),
      throwsA(isA<VaultException>()),
    );
  });

  test('deletes files and folders but never the root', () async {
    await vault.writeText('p/a.md', '');
    await vault.delete('p');
    expect(await vault.exists('p'), isFalse);
    expect(() => vault.delete(''), throwsA(isA<VaultException>()));
  });

  test('rejects paths escaping the vault', () {
    expect(() => normalizeVaultPath('../x'), throwsA(isA<VaultException>()));
    expect(() => normalizeVaultPath('/etc'), throwsA(isA<VaultException>()));
    expect(() => normalizeVaultPath(r'a\b'), throwsA(isA<VaultException>()));
    expect(normalizeVaultPath('a//./b/'), 'a/b');
  });

  test('stat returns null for missing entries', () async {
    expect(await vault.stat('nada.md'), isNull);
    await vault.writeText('n.md', 'abc');
    final stat = await vault.stat('n.md');
    expect(stat!.size, 3);
    expect(stat.isDirectory, isFalse);
  });
}
