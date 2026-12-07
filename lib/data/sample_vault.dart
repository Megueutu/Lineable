import 'package:lineable/data/vault/vault_repository.dart';
import 'package:lineable/domain/models.dart';

/// Seeds a small example vault (onboarding): a travel Space with a
/// Sub-espaço, a static folder, connected notes and two Lines.
abstract final class SampleVault {
  static Future<void> seed(VaultRepository repo) async {
    final viagem = await repo.createSpace('Viagem 2026');
    await repo.updateFolder(
      viagem,
      set: {
        'icon': '🧭',
        'theme': {'accent': '#E8C07A'},
      },
      description:
          '\nPlanejamento da viagem pela Ásia. Toque e segure um node para '
          'conectar, ou use as Lines para ver o roteiro.\n',
    );
    final china = await repo.createFolder(
      parent: viagem,
      type: FolderType.subspace,
      title: 'China',
    );
    final refs = await repo.createFolder(
      parent: viagem,
      type: FolderType.static,
      title: 'Referências',
    );

    Future<String> note(
      String folder,
      String title, {
      String body = '',
      String? date,
      List<String> tags = const [],
      List<LinkRef> links = const [],
    }) async {
      final path = await repo.createNote(
        folder: folder,
        title: title,
        body: body,
        tags: tags,
        links: links,
      );
      if (date != null) await repo.updateNote(path, set: {'date': date});
      return path;
    }

    await note(
      viagem,
      'Tóquio',
      date: '2026-01-28',
      tags: ['japao'],
      body:
          '# Tóquio\nChegada por Haneda. Bairros: **Shibuya**, *Asakusa*.\n\n'
          '- [x] Reservar hotel\n- [ ] Comprar JR Pass\n\nDepois: [[quioto]].',
    );
    await note(
      viagem,
      'Quioto',
      date: '2026-02-01',
      tags: ['japao'],
      body: 'Templos e jardins. Seguir para [[xangai|Xangai]].',
    );
    await note(
      china,
      'Xangai',
      date: '2026-02-05',
      tags: ['china'],
      body: '## Xangai\nThe Bund à noite.',
    );
    await note(
      china,
      'Pequim',
      date: '2026-02-10',
      tags: ['china'],
      links: const [LinkRef(to: 'xangai', label: 'trem-bala')],
      body: 'Cidade Proibida e Muralha.',
    );
    await note(
      china,
      'Ano Novo Chinês',
      date: '2026-02-17',
      tags: ['china', 'cultura'],
      body: '> Festival da Primavera.\n\nAssistir em [[pequim|Pequim]].',
    );
    await note(
      viagem,
      'Orçamento',
      body: '| item | valor |\n- Passagens\n- Hotéis\n- Trens',
      links: const [
        LinkRef(to: 'toquio'),
        LinkRef(to: 'pequim'),
      ],
    );
    await note(
      refs,
      'Guia de trens',
      body: 'Links e horários úteis. Veja [[pequim]].',
    );

    await repo.createLine(
      folder: viagem,
      title: 'Roteiro',
      color: '#0090FF',
      nodes: ['toquio', 'quioto', 'xangai', 'pequim', 'ano-novo-chines'],
    );
    await repo.createLine(
      folder: viagem,
      title: 'Japão',
      color: '#E5484D',
      mode: LineMode.auto,
      filter: {'tag': 'japao'},
      sort: 'date',
    );

    final estudos = await repo.createSpace('Estudos');
    await repo.updateFolder(estudos, set: {'layout': 'radial', 'icon': '📚'});
    await note(estudos, 'Flutter', tags: ['dev'], body: 'Widgets e render.');
    await note(
      estudos,
      'Grafos',
      tags: ['dev'],
      body: 'Barnes–Hut, layouts de força. Usado em [[flutter]].',
    );
    await note(
      estudos,
      'Markdown',
      body: 'Sintaxe. Relacionado: [[grafos]] e [[flutter]].',
    );
    await note(
      '',
      'Ideias soltas',
      body: 'Notas fora de espaços aparecem em **Soltas**.',
    );
  }
}
