import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/data/sample_vault.dart';
import 'package:lineable/data/vault/memory_vault_storage.dart';
import 'package:lineable/data/vault_service.dart';

void main() {
  test('sample vault indexes into a usable graph', () async {
    final service = await VaultService.withStorage(
      storage: MemoryVaultStorage(),
      executor: NativeDatabase.memory(),
    );
    await SampleVault.seed(service.repository);
    final spaces = await service.queries.watchSpaces().first;
    expect(spaces.map((s) => s.title), containsAll(['Viagem 2026', 'Estudos']));

    final graph = (await service.queries.graph('viagem-2026'))!;
    expect(graph.nodes.length, greaterThanOrEqualTo(5));
    expect(graph.edges, isNotEmpty);
    final roteiro = graph.lines.firstWhere((l) => l.def.id == 'roteiro');
    expect(roteiro.nodeIds, hasLength(5));
    final japao = graph.lines.firstWhere((l) => l.def.id == 'japao');
    expect(japao.nodeIds, ['toquio', 'quioto']);
    await service.close();
  });
}
