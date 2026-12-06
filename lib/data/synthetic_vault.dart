import 'dart:math';

import 'package:lineable/data/vault/vault_storage.dart';
import 'package:lineable/domain/codecs.dart';
import 'package:lineable/domain/frontmatter.dart';
import 'package:lineable/domain/models.dart';

/// Generates deterministic vaults for benchmarks and demos (`tech.md` §8).
class SyntheticVault {
  new({required this.notes, this.spaces = 5, this.seed = 42});

  final int notes;
  final int spaces;
  final int seed;

  static const _words = [
    'grafo',
    'linha',
    'viagem',
    'ideia',
    'projeto',
    'estudo',
    'aula',
    'livro',
    'resumo',
    'reunião',
    'roteiro',
    'pesquisa',
    'cidade',
    'música',
    'código',
    'design',
    'história',
    'mapa',
    'tarefa',
    'diário',
    'cultura',
    'ciência',
  ];
  static const _tags = [
    'estudo',
    'trabalho',
    'viagem',
    'ideia',
    'leitura',
    'urgente',
  ];
  static const _colors = [
    '#E5484D',
    '#F76B15',
    '#FFC53D',
    '#46A758',
    '#12A594',
    '#0090FF',
    '#6E56CF',
    '#D6409F',
  ];

  Future<void> writeTo(VaultStorage storage) async {
    final random = Random(seed);
    final spacePaths = [for (var s = 0; s < spaces; s++) 'espaco-${s + 1}'];
    for (final (i, space) in spacePaths.indexed) {
      await storage.writeText(
        '$space/$metaFileName',
        Frontmatter.compose({
          'type': 'space',
          'title': 'Espaço ${i + 1}',
          'theme': {'accent': _colors[i % _colors.length]},
        }, 'Espaço sintético para testes.\n'),
      );
    }

    final ids = [for (var n = 0; n < notes; n++) 'nota-${n + 1}'];
    final homes = [for (var n = 0; n < notes; n++) spacePaths[n % spaces]];

    for (var n = 0; n < notes; n++) {
      // Links mostly stay inside the Space, with a few cross-Space references.
      final linkCount = random.nextInt(4);
      final links = <String>{};
      for (var l = 0; l < linkCount; l++) {
        final sameSpace = random.nextDouble() < 0.9;
        var target = random.nextInt(notes);
        if (sameSpace) target = target - (target % spaces) + (n % spaces);
        if (target < notes && target != n) links.add(ids[target]);
      }
      final title =
          '${_words[random.nextInt(_words.length)]} ${_words[random.nextInt(_words.length)]} ${n + 1}';
      final wiki = random.nextBool() && n > 0
          ? '\n\nVeja também [[${ids[random.nextInt(n)]}]].'
          : '';
      final data = <String, Object?>{
        'title': title,
        'tags': [_tags[random.nextInt(_tags.length)]],
        'date':
            '2026-${(1 + random.nextInt(12)).toString().padLeft(2, '0')}-${(1 + random.nextInt(28)).toString().padLeft(2, '0')}',
        if (links.isNotEmpty)
          'links': NoteCodec.encodeLinks([
            for (final t in links) LinkRef(to: t),
          ]),
        if (random.nextDouble() < 0.05) 'pinned': true,
      };
      await storage.writeText(
        '${homes[n]}/${ids[n]}.md',
        Frontmatter.compose(
          data,
          'Nota sintética número ${n + 1} sobre $title.$wiki\n',
        ),
      );
    }

    for (final (i, space) in spacePaths.indexed) {
      final members = [
        for (var n = i; n < notes && n < i + spaces * 8; n += spaces) ids[n],
      ];
      await storage.writeText(
        '$space/trilha.line.md',
        Frontmatter.compose(
          LineCodec.initialData(
            title: 'Trilha ${i + 1}',
            color: _colors[(i + 3) % _colors.length],
            nodes: members,
          ),
          '',
        ),
      );
    }
  }
}
