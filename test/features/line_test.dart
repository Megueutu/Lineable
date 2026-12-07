import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/data/vault_service.dart';
import 'package:lineable/features/line/line_data.dart';

import '../helpers/test_vault.dart';

void main() {
  late VaultService service;

  setUp(() async {
    service = await openMemoryVault();
    final repo = service.repository;
    final viagem = await repo.createSpace('Viagem');
    for (final (title, date) in [
      ('Pequim', '2026-02-10'),
      ('Xangai', '2026-02-03'),
      ('Ano Novo Chinês', '2026-02-17'),
    ]) {
      final path = await repo.createNote(folder: viagem, title: title);
      await repo.updateNote(path, set: {'date': date});
    }
    await repo.createLine(
      folder: viagem,
      title: 'Roteiro',
      color: '#0090FF',
      nodes: ['pequim', 'ano-novo-chines', 'xangai'],
    );
  });
  tearDown(() => service.close());

  test('byDate orders dated notes and keeps undated last', () async {
    final def = await service.repository.readLine('viagem/roteiro.line.md');
    final ids = await service.queries.lineNodeIds(def);
    final notes = await service.queries.notesByIds(ids);
    expect(notes.map((n) => n.id), ['pequim', 'ano-novo-chines', 'xangai']);
    expect(byDate(notes).map((n) => n.id), [
      'xangai',
      'pequim',
      'ano-novo-chines',
    ]);
  });

  testWidgets('focus a line, open its timeline and walk it from a note', (
    tester,
  ) async {
    await pumpApp(tester, service);
    await tester.tap(find.text('Viagem').first);
    await pumpFor(tester);

    await tester.tap(find.text('Roteiro'));
    await pumpFor(tester, 6);
    expect(find.text('Timeline'), findsOneWidget);

    await tester.tap(find.text('Timeline'));
    await pumpFor(tester);
    expect(find.text('Line · 3 nodes'), findsOneWidget);
    expect(find.text('10 fev\n2026'), findsOneWidget);

    await tester.tap(find.text('Por data'));
    await pumpFor(tester, 4);
    final xangai = tester.getTopLeft(find.text('Xangai'));
    final pequim = tester.getTopLeft(find.text('Pequim'));
    expect(xangai.dy, lessThan(pequim.dy));

    await tester.tap(find.text('Manual'));
    await pumpFor(tester, 4);
    await tester.tap(find.text('Ano Novo Chinês'));
    await pumpFor(tester);
    expect(find.text('Roteiro · 2/3'), findsOneWidget);

    await tester.tap(find.text('Xangai').last);
    await pumpFor(tester);
    expect(find.text('Roteiro · 3/3'), findsOneWidget);
    await unmount(tester);
  });
}
