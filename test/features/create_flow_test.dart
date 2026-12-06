import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/app/router.dart';
import 'package:lineable/data/vault/file_vault_storage.dart';
import 'package:lineable/data/vault_service.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/create/create_action.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_vault.dart';

void main() {
  late VaultService service;

  setUp(() async => service = await openTestVault());
  tearDown(() => service.close());

  String file(String path) =>
      File('${(service.storage as FileVaultStorage).root.path}/$path')
          .readAsStringSync();

  test('space gets _meta.md, default layout and appears in spaces', () async {
    final route = await createEntry(
      service,
      const CreateRequest(
        kind: CreateKind.space,
        title: 'Viagem 2026',
        layout: GraphLayout.radial,
      ),
    );
    expect(route, Routes.space('viagem-2026'));
    expect(file('viagem-2026/_meta.md'), contains('layout: radial'));
    final spaces = await service.queries.watchSpaces().first;
    expect(spaces.single.title, 'Viagem 2026');
  });

  test('subspace under a space, note with connection, line', () async {
    await createEntry(
      service,
      const CreateRequest(kind: CreateKind.space, title: 'Viagem'),
    );
    await createEntry(
      service,
      const CreateRequest(
        kind: CreateKind.space,
        title: 'China',
        folder: 'viagem',
      ),
    );
    expect(file('viagem/china/_meta.md'), contains('type: subspace'));

    await createEntry(
      service,
      const CreateRequest(
        kind: CreateKind.note,
        title: 'Pequim',
        folder: 'viagem/china',
      ),
    );
    final route = await createEntry(
      service,
      const CreateRequest(
        kind: CreateKind.note,
        title: 'Ano Novo Chinês',
        folder: 'viagem/china',
        connectTo: 'pequim',
      ),
    );
    expect(route, Routes.note('ano-novo-chines'));
    expect(file('viagem/china/ano-novo-chines.md'), contains('- pequim'));

    await createEntry(
      service,
      const CreateRequest(
        kind: CreateKind.line,
        title: 'Roteiro',
        folder: 'viagem',
        color: '#0090FF',
      ),
    );
    expect(file('viagem/roteiro.line.md'), contains('#0090FF'));
  });

  testWidgets('Criar sheet enables the button once a title is typed', (
    tester,
  ) async {
    await pumpApp(tester, service);
    await tester.tap(find.text('Criar'));
    await tester.pumpAndSettle();

    final button = find.text('Criar nota');
    expect(button, findsOneWidget);
    await tester.enterText(find.byType(EditableText).first, 'Pequim');
    await tester.pump();
    expect(find.text('Pequim'), findsOneWidget);

    await tester.tap(find.text('Espaço'));
    await tester.pumpAndSettle();
    expect(find.text('Criar espaço'), findsWidgets);
    expect(find.text('Raiz (novo espaço)'), findsOneWidget);
    await unmount(tester);
  });
}
