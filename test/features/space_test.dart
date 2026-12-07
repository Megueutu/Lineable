import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/app/providers.dart';
import 'package:lineable/app/router.dart';
import 'package:lineable/data/vault_service.dart';
import 'package:lineable/design/theme.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/domain/models.dart';
import 'package:lineable/features/common/space_theme_scope.dart';
import 'package:lineable/features/graph/graph_view.dart';
import 'package:lineable/features/space/space_graph.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_vault.dart';

void main() {
  late VaultService service;

  setUp(() async {
    service = await openMemoryVault();
    final repo = service.repository;
    final viagem = await repo.createSpace('Viagem');
    await repo.updateFolder(
      viagem,
      set: {
        'theme': {
          'accent': '#E5484D',
          'font': {'heading': 'Newsreader'},
        },
      },
    );
    final china = await repo.createFolder(
      parent: viagem,
      type: FolderType.subspace,
      title: 'China',
    );
    await repo.updateFolder(
      china,
      set: {
        'theme': {'accent': '#0090FF'},
      },
    );
    await repo.createFolder(
      parent: viagem,
      type: FolderType.static,
      title: 'Referências',
    );
    await repo.createNote(folder: viagem, title: 'Roteiro');
    await repo.createLine(folder: viagem, title: 'Dia a dia', color: '#46A758');
    await repo.createSpace('Trabalho');
  });
  tearDown(() => service.close());

  Future<LineableTokens> tokensIn(WidgetTester tester, String path) async {
    late LineableTokens tokens;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [vaultServiceProvider.overrideWith((ref) => service)],
        child: MaterialApp(
          theme: buildTheme(Brightness.dark),
          home: SpaceThemeScope(
            path: path,
            child: Builder(
              builder: (context) {
                tokens = context.tokens;
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );
    await pumpFor(tester, 6);
    return tokens;
  }

  testWidgets('space theme applies and is inherited by sub-spaces only', (
    tester,
  ) async {
    final viagem = await tokensIn(tester, 'viagem');
    expect(viagem.accent, const Color(0xFFE5484D));
    expect(viagem.headingFont, 'Newsreader');

    final china = await tokensIn(tester, 'viagem/china');
    expect(china.accent, const Color(0xFF0090FF));
    expect(china.headingFont, 'Newsreader', reason: 'inherited');

    final trabalho = await tokensIn(tester, 'trabalho');
    expect(trabalho.accent, LineableTokens.defaultAccent);
    expect(trabalho.headingFont, 'InterTight');
    await unmount(tester);
  });

  testWidgets('space opens as a graph and lists children', (tester) async {
    await pumpApp(tester, service);
    await tester.tap(find.text('Viagem').first);
    await pumpFor(tester);
    expect(find.byType(GraphView), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Lista'));
    await pumpFor(tester);
    expect(find.text('China'), findsOneWidget);
    expect(find.text('Referências'), findsOneWidget);
    expect(find.text('Roteiro'), findsOneWidget);
    expect(find.text('Dia a dia'), findsOneWidget);

    await tester.tap(find.text('Referências'));
    await pumpFor(tester);
    expect(find.text('Pasta vazia'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('canvas connections reach the graph live', (tester) async {
    await pumpApp(tester, service);
    await tester.tap(find.text('Viagem').first);
    await pumpFor(tester);
    final state = tester.state<SpaceGraphState>(find.byType(SpaceGraph));
    final before = state.controller!.scene.edges.length;

    await service.repository.createNote(folder: 'viagem', title: 'Pequim');
    await pumpFor(tester);
    final roteiro = await service.queries.pathOfNote('roteiro');
    await service.repository.connect(roteiro!, const LinkRef(to: 'pequim'));
    await pumpFor(tester);

    expect(state.controller!.scene.nodes.length, 4);
    expect(state.controller!.scene.edges.length, before + 2);
    expect(await service.storage.readText(roteiro), contains('pequim'));
    await unmount(tester);
  });

  testWidgets('restyling a node keeps the camera and controller', (
    tester,
  ) async {
    await pumpApp(tester, service);
    await tester.tap(find.text('Viagem').first);
    await pumpFor(tester);
    final state = tester.state<SpaceGraphState>(find.byType(SpaceGraph));
    final controller = state.controller!;
    controller.camera.set(const Offset(123, 45), 1.7);

    final roteiro = await service.queries.pathOfNote('roteiro');
    await service.repository.updateNote(roteiro!, set: {'color': '#E5484D'});
    await pumpFor(tester);

    expect(state.controller, same(controller));
    expect(controller.camera.offset, const Offset(123, 45));
    expect(controller.camera.scale, 1.7);
    final i = controller.scene.indexOf['roteiro']!;
    expect(controller.scene.nodes[i].color, const Color(0xFFE5484D));
    await unmount(tester);
  });

  test('routes encode folder paths', () {
    expect(Routes.space('viagem/china'), '/space/viagem%2Fchina');
  });
}
