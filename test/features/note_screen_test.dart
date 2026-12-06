import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/data/vault_service.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_vault.dart';

void main() {
  late VaultService service;

  setUp(() async {
    service = await openMemoryVault();
    final pequim = await service.repository.createNote(
      folder: '',
      title: 'Pequim',
      tags: ['china'],
    );
    await service.repository.createNote(
      folder: '',
      title: 'Ano Novo Chinês',
      body: 'Festa em [[pequim|Pequim]].',
    );
    await service.repository.updateNote(pequim, set: {'nota': 5});
  });
  tearDown(() => service.close());

  testWidgets('opens a note in the Documento layout', (tester) async {
    await pumpApp(tester, service);
    await tester.tap(find.text('Pequim'));
    await pumpFor(tester);

    expect(find.text('#china'), findsOneWidget);
    expect(find.text('nota: 5'), findsOneWidget);
    expect(find.text('CONEXÕES'), findsOneWidget);
    expect(find.text('Ano Novo Chinês'), findsOneWidget);
    expect(find.text('backlink'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('editing shows the format bar, suggests links and saves', (
    tester,
  ) async {
    await pumpApp(tester, service);
    await tester.tap(find.text('Ano Novo Chinês'));
    await pumpFor(tester);

    final body = find.byWidgetPredicate(
      (w) => w is EditableText && w.controller.text.startsWith('Festa'),
    );
    await tester.tap(body);
    await pumpFor(tester, 4);
    expect(find.text('Concluir'), findsOneWidget);

    await tester.enterText(body, 'Festa em [[peq');
    await pumpFor(tester, 6);
    expect(find.text('Pequim'), findsWidgets);

    await tester.tap(find.text('Pequim').last);
    await pumpFor(tester);
    final path = await service.queries.pathOfNote('ano-novo-chines');
    expect(
      await service.storage.readText(path!),
      endsWith('Festa em [[pequim|Pequim]]'),
    );
    await unmount(tester);
  });
}
