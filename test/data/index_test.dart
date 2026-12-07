import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/data/synthetic_vault.dart';
import 'package:lineable/data/vault_service.dart';
import 'package:lineable/domain/models.dart';

void main() {
  late Directory dir;
  late VaultService vault;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('index_test_');
    vault = await VaultService.open(
      root: dir,
      executor: NativeDatabase.memory(),
    );
  });

  tearDown(() async {
    await vault.close();
    dir.deleteSync(recursive: true);
  });

  test('indexes writes made through the repository', () async {
    final repo = vault.repository;
    final space = await repo.createSpace('Viagem 2026');
    await repo.createNote(
      folder: space,
      title: 'Ano Novo Chinês',
      body: 'Lanternas vermelhas.\n',
    );
    final spaces = await vault.queries.watchSpaces().first;
    expect(spaces.single.title, 'Viagem 2026');
    expect(spaces.single.noteCount, 1);

    final hits = await vault.queries.search('lanterna');
    expect(hits.single.title, 'Ano Novo Chinês');
    final accentless = await vault.queries.search('chines');
    expect(accentless, hasLength(1));
  });

  test('graph contains local notes, folders, references and lines', () async {
    final repo = vault.repository;
    final a = await repo.createSpace('A');
    final b = await repo.createSpace('B');
    await repo.createFolder(parent: a, type: FolderType.subspace, title: 'Sub');
    final n1 = await repo.createNote(
      folder: a,
      title: 'Um',
      body: 'Ver [[dois]].\n',
    );
    await repo.createNote(folder: a, title: 'Dois');
    await repo.createNote(folder: b, title: 'Fora');
    await repo.connect(n1, const LinkRef(to: 'fora', label: 'cita'));
    await repo.createLine(
      folder: a,
      title: 'Trilha',
      color: '#E5484D',
      nodes: ['dois', 'um', 'fantasma'],
    );

    final graph = (await vault.queries.graph(a))!;
    final kinds = {for (final n in graph.nodes) n.key: n.kind};
    expect(kinds['um'], NodeKind.note);
    expect(kinds['dois'], NodeKind.note);
    expect(kinds['a/sub'], NodeKind.subspace);
    expect(kinds['fora'], NodeKind.reference);
    expect(
      graph.edges.map((e) => '${e.from}->${e.to}'),
      containsAll(['um->dois', 'um->fora']),
    );
    expect(graph.lines.single.nodeIds, ['dois', 'um']);
  });

  test('auto lines filter by tag and sort by date', () async {
    final repo = vault.repository;
    final s = await repo.createSpace('S');
    final late = await repo.createNote(
      folder: s,
      title: 'Tarde',
      tags: ['fac'],
    );
    await repo.updateNote(late, set: {'date': '2026-05-01'});
    final early = await repo.createNote(
      folder: s,
      title: 'Cedo',
      tags: ['fac'],
    );
    await repo.updateNote(early, set: {'date': '2026-01-01'});
    await repo.createNote(folder: s, title: 'Outra', tags: ['x']);
    final linePath = await repo.createLine(
      folder: s,
      title: 'Faculdade',
      mode: LineMode.auto,
      filter: {'tag': 'fac'},
      sort: 'date',
    );
    final def = await repo.readLine(linePath);
    expect(await vault.queries.lineNodeIds(def), ['cedo', 'tarde']);
  });

  test('rename uses the index to rewrite references', () async {
    final repo = vault.repository;
    final s = await repo.createSpace('S');
    final alvo = await repo.createNote(folder: s, title: 'Alvo');
    final fonte = await repo.createNote(
      folder: s,
      title: 'Fonte',
      body: '[[alvo]]\n',
    );
    await repo.renameNoteId(alvo, 'destino');
    expect((await repo.readNote(fonte)).body, '[[destino]]\n');
    expect(await vault.queries.pathOfNote('destino'), 's/destino.md');
    expect(await vault.queries.pathOfNote('alvo'), isNull);
  });

  test('loose notes have no connections', () async {
    final repo = vault.repository;
    final s = await repo.createSpace('S');
    final a = await repo.createNote(folder: s, title: 'A');
    await repo.createNote(folder: s, title: 'B');
    await repo.createNote(folder: s, title: 'Solta');
    await repo.connect(a, const LinkRef(to: 'b'));
    final loose = await vault.queries.watchLooseNotes().first;
    expect(loose.map((n) => n.id), ['solta']);
  });

  test('sync picks up external edits and deletions', () async {
    final s = await vault.repository.createSpace('S');
    File('${dir.path}/$s/externa.md')
        .writeAsStringSync('---\ntitle: Externa\n---\nfeita fora do app\n');
    var stats = await vault.indexer.sync();
    expect(stats.updated, 1);
    expect(await vault.queries.pathOfNote('externa'), 's/externa.md');

    File('${dir.path}/$s/externa.md').deleteSync();
    stats = await vault.indexer.sync();
    expect(stats.removed, 1);
    expect(await vault.queries.pathOfNote('externa'), isNull);
  });

  test('broken frontmatter does not break indexing', () async {
    final s = await vault.repository.createSpace('S');
    File('${dir.path}/$s/quebrada.md')
        .writeAsStringSync('---\ntitle: [sem fechar\n---\ncorpo\n');
    await vault.indexer.sync();
    expect(await vault.queries.pathOfNote('quebrada'), 's/quebrada.md');
  });

  test('indexes a 2k-note synthetic vault and searches quickly', () async {
    await SyntheticVault(notes: 2000).writeTo(vault.storage);
    final indexWatch = Stopwatch()..start();
    final stats = await vault.indexer.sync();
    indexWatch.stop();
    expect(stats.updated, greaterThanOrEqualTo(2000));

    await vault.queries.search('grafo');
    final searchWatch = Stopwatch()..start();
    final hits = await vault.queries.search('grafo linha');
    searchWatch.stop();
    expect(hits, isNotEmpty);
    expect(searchWatch.elapsedMilliseconds, lessThan(50));

    final second = await vault.indexer.sync();
    expect(second.updated, 0, reason: 'unchanged files must not be reparsed');
    // Benchmark output for humans reading the test log.
    // ignore: avoid_print
    print(
      'index 2k: ${indexWatch.elapsedMilliseconds} ms, search: ${searchWatch.elapsedMicroseconds} µs',
    );
  }, tags: 'benchmark');
}
