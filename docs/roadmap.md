# Lineable — Roadmap

> Ordem de construção do MVP. Cada fase termina com algo rodando no Android e testes passando. Base: [`spec.md`](spec.md), [`tech.md`](tech.md), [`../DESIGN.md`](../DESIGN.md), protótipos no canvas de design.

Legenda: ☐ a fazer · ◐ em andamento · ☑ pronto

## Fase 0 — Fundação ◐
> Feito: SDK 3.50.2 + Android SDK, dependências, lints, tokens, fontes, shell com rotas, CI verde, APK debug compilando. Falta: ver o app rodando num aparelho/emulador.
- Instalar Flutter SDK + Android SDK; `flutter doctor` verde.
- Dependências do `tech.md` no `pubspec.yaml`; `very_good_analysis`; estrutura de pastas (`app/ design/ data/ domain/ features/`).
- Fontes empacotadas; `tokens.dart` 1:1 com o `DESIGN.md`; tema escuro e claro.
- Shell do app: `go_router` com telas vazias (Inicial, Espaço, Nota, Pasta, Ajustes).
- CI no GitHub Actions (analyze, test, build APK).
- **Pronto quando**: app abre no Android com o fundo escovado e navega entre telas vazias; CI verde.

## Fase 1 — Domínio e vault ☑
- Modelos (`Note`, `Folder`, `Line`, `Edge`, `Theme`) com `freezed`.
- Parser/serializador de frontmatter (chaves reservadas + propriedades livres), preservando o que não entende.
- Geração de id/slug e resolução de colisões; renomear id reescrevendo referências.
- `VaultStorage` (interface) + implementação em arquivos com escrita atômica.
- **Pronto quando**: testes de unidade cobrindo ida-e-volta de `.md`, slugs e renomeação.

## Fase 2 — Índice ☑
- Schema drift (`tech.md` §5), indexador incremental em isolate, reconstrução total.
- Resolução de conexões (wikilinks `[[id|Título]]` + `links:`), backlinks, tags, propriedades.
- Busca FTS5; Lines automáticas como consultas.
- `tool/gen_vault.dart` (vaults sintéticos).
- **Pronto quando**: indexar 10k notas sintéticas e responder busca < 50 ms em teste.
- _Feito_: 2k notas indexam em ~2,5 s e a busca responde em ~1 ms (teste `benchmark`); arquivos ilegíveis são ignorados e listados. _Pendente_: rodar o benchmark com 10k e trocar a remoção no FTS para rowid.

## Fase 3 — Sistema de componentes ☑
- `AppBackground`, `GlassBar`, `GlassSheet`, `MetalCard`, `MetalButton` (primary/secondary/ghost/icon), `Dock`, `SpaceCard`, `NoteRow`, `LineChip`, `PropertyChip`, `Breadcrumb`, `SearchField`, `NodeShape`.
- Widgetbook com todos; golden tests escuro/claro; "Reduzir transparência".
- **Pronto quando**: catálogo navegável no Widgetbook e goldens aprovados.
- _Feito_: catálogo como rota de debug (`/dev/catalog`) em vez de Widgetbook (menos um app para manter); testes de widget dos componentes. Goldens ficam para a Fase 10 (renderização de fonte difere entre Windows e o Linux do CI).

## Fase 4 — Inicial, Criar e Ajustes ☑
- Inicial (Carrossel): Espaços com prévia (placeholder até a Fase 8), notas com filtros Recentes/Soltas/Fixadas, busca global.
- Sheet Criar (Nota/Espaço/Line, Salvar em, Conectar a).
- Ajustes (tema, transparência, textura, layout padrão, reconstruir índice).
- **Pronto quando**: criar Espaço e nota pelo app gera os `.md` certos e aparece na inicial.
- _Feito_: vault em `<documentos>/Lineable`, índice no diretório de suporte, ajustes em `settings.json`; busca em tela própria (`/search`).

## Fase 5 — Nota ☑
- Layout Documento: banner, ícone/avatar, título, chips de propriedades, conexões.
- Editor com live preview, barra de formatação, autocomplete `[[`, salvamento com debounce.
- Importar imagens para `_assets/` (banner/avatar) com thumbnail.
- **Pronto quando**: editar uma nota de 50 KB sem travar e o `.md` resultante abrir corretamente no Obsidian.
- _Feito_: estilização por linha com cache (50 KB: ~7 ms frio, ~5 ms após edição); salvamento serializado com debounce de 500 ms; frontmatter editado preservando formato. Navegação anterior/próxima da Line fica na Fase 9.

## Fase 6 — Pastas, Sub-espaços e tema por Espaço ☑
- Tela de Pasta Estática; navegação para Sub-espaço com breadcrumb.
- `_meta.md`: accent, fontes, fundo, paleta de Lines, herança pelos sub-espaços.
- Visualização em lista do Espaço.
- **Pronto quando**: trocar o accent/fonte de um Espaço reflete nele e nos sub-espaços, sem afetar os outros.
- _Feito_: `SpaceThemeScope` aplica accent, fontes (Inter, Inter Tight, Newsreader, JetBrains Mono) e tom de fundo; notas herdam o tema da pasta. Fontes do Google sob demanda ficam para depois do MVP.

## Fase 7 — Motor do grafo ◐
- Câmera (pan/zoom/toque), camadas de `CustomPainter`, quadtree, LOD, cache de rótulos.
- Isolate de simulação Barnes–Hut com `TransferableTypedData`; pin/unpin; warm start.
- Benchmarks de `tech.md` §3.4 com o vault sintético.
- **Pronto quando**: 2k nodes a 60 fps e 10k a ≥45 fps em perfil, num Android intermediário.
- _Feito_: simulação Barnes–Hut (500 nodes assentam em ~0,27 s; tick de 2k ~4,4 ms no desktop), isolate com `TransferableTypedData`, layouts árvore/radial, câmera própria, índice espacial em grade, 3 camadas com LOD e cache de rótulos. Gravação de frame: 2k nodes ~2,4 ms (zoom 1) / ~4,3 ms (zoom 0,5); 10k ~0,5 ms (pontos). _Pendente_: medir fps em `--profile` num Android real.

## Fase 8 — Tela do Espaço ☑
- Grafo integrado ao índice; formatos em 3 níveis; node solto/referência.
- Long-press (menu), conectar por menu ou borda, mover temporário.
- Layouts força/árvore/radial; prévias PNG para a inicial.
- **Pronto quando**: criar conexões no canvas grava `links:` e o grafo reage em tempo real.
- _Feito_: conexão pelo menu do long-press (arrastar até a borda fica para depois); arrastar move o node temporariamente (pin/unpin); posições salvas no índice para warm start.

## Fase 9 — Lines ☑
- Lines manuais e automáticas (`.line.md`), cores, chips na barra inferior.
- Anel segmentado, arestas paralelas estilo metrô.
- Foco (esmaecimento, numeração, cartão), Timeline (manual/por data), navegação anterior/próxima na Nota.
- **Pronto quando**: os protótipos de Foco e Timeline estão reproduzidos e editar a ordem altera o `.line.md`.
- _Feito_: chips com foco, anéis segmentados, trilhos coloridos, numeração no foco, cartão de foco, Timeline (Manual/Por data, Adicionar nota, Ver no grafo), anterior/próxima na nota, "Adicionar à line" no menu do node.

## Fase 10 — Polimento e release ◐
- Estados vazios, onboarding com vault de exemplo, tema claro revisado, animações do `DESIGN.md` §7.
- Passe de performance (DevTools), tamanho do APK, ícone e splash.
- APK de release assinado.
- **Pronto quando**: APK instalável, metas de performance cumpridas, checklist do MVP (`spec.md` §8) completo.
- _Feito_: vault de exemplo, estados vazios, transições (240 ms), sheet e foco animados, ícone e splash escuro, assinatura via `key.properties`, APK de release compilando. Tema claro conferido em renderização (`tool/render_screens_test.dart`, sombras suavizadas). _Pendente_: medir no Android real, keystore de release (do usuário).

## Depois do MVP
Sincronização, pasta do usuário (SAF), iOS (com Mac/CI), conexões entre níveis, formatos customizados, export/import zip, fontes sob demanda.

## Revisão (dez/2026)
Revisão estruturada por subagente (mapa, 5 dimensões, auto-grill, plano). Aplicado: escrita serializada por arquivo, notas com YAML inválido editadas e salvas como texto (com aviso), erro de salvamento visível com "Tentar de novo", exclusão sem reaparecer, ações com aviso de falha, sync tolerante a arquivos ilegíveis, prefixos de pasta sem `LIKE`, controlador do grafo preservado ao reestilizar (câmera não pula), providers `autoDispose` com keepAlive de 30 s, benchmarks marcados e fora do CI.
Segunda leva (também aplicada): FTS por rowid; atualização do grafo e das Lines só quando o que mostram muda; índice abrindo sem bloquear (sync em segundo plano, aviso "Indexando…", arquivos ignorados em Ajustes); lixeira `.trash/` com "Desfazer" para notas e espaços, "Esvaziar lixeira" em Ajustes; fixar/desafixar pelo menu; editor sem estilo acima de 200 KB, sublinhado do IME, autocomplete `[[` olhando só 64 caracteres; nodes do grafo acessíveis ao TalkBack (alvo de 44 px); um só desfoque compartilhado (`BackdropGroup`); `NodeActions` e painéis da nota em arquivos próprios; testes do autosave em tempo simulado.
Restante: validar tudo num Android real (performance, TalkBack, IME com teclado de verdade).
