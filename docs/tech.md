# Lineable — Tecnologia e performance

> Complementa [`spec.md`](spec.md) (produto) e [`../DESIGN.md`](../DESIGN.md) (visual). Aqui: **como** construir telas e componentes e **como** manter o app rápido com muitos nodes e muitos Espaços.

## 1. Pacotes

| Camada | Pacote | Papel | Equivalente Android |
|---|---|---|---|
| Estado / DI | `flutter_riverpod`, `riverpod_annotation` + `riverpod_generator` | providers, `family` por Espaço, `autoDispose` | ViewModel + Hilt |
| Navegação | `go_router` | rotas tipadas, deep links (`/space/:id`, `/note/:id`) | Navigation Compose |
| Índice | `drift`, `drift_flutter`, `sqlite3_flutter_libs` | SQLite em isolate de fundo, FTS5 | Room |
| Modelos | `freezed`, `freezed_annotation` | modelos imutáveis, `copyWith`, unions | data classes / sealed |
| Arquivos | `path_provider`, `path` | diretório do vault | Context.filesDir |
| Frontmatter | `yaml` + parser próprio | ler/escrever YAML | — |
| Imagens | `image` (em isolate) | redimensionar banner/avatar na importação | — |
| Ícones | `lucide_icons_flutter` | ícones de traço | Material Icons |
| UI base | `shad` | primitivos (popover, select, toast), sempre encapsulados | — |
| Catálogo | `widgetbook` (app separado em `widgetbook/`) | storybook dos componentes | Compose Preview |
| Lint | `very_good_analysis` | regras estritas | ktlint/detekt |
| Testes | `flutter_test`, `mocktail`, `integration_test`, golden tests | unidade, widget, visual, E2E | JUnit/Espresso |

Fontes (Inter, Inter Tight, JetBrains Mono + conjunto curado para Espaços) empacotadas em `assets/fonts/` — sem download em runtime.

## 2. Arquitetura

```
UI (features/*)  ──watch──▶  providers (Riverpod)  ──▶  repositórios (domain)
                                                         │
                                  ┌──────────────────────┴───────────────┐
                                  ▼                                      ▼
                         VaultStorage (.md, verdade)            IndexDb (drift, cache)
                                  │                                      ▲
                                  └──────── Indexer (isolate) ───────────┘
```

- **Toda escrita passa pelo repositório**: grava o `.md` (atômico: arquivo temporário + rename) e atualiza o índice na mesma operação. Sem file watcher no MVP (o vault é interno; só o app escreve).
- **Leitura vem do índice** (rápido); o `.md` só é lido inteiro ao abrir a nota no editor.
- **Inicialização**: o índice abre imediatamente com o que tem; em paralelo, o Indexer compara `mtime`+`size` de cada arquivo com o índice e reindexa só o que mudou (ou tudo, se o índice sumiu).

## 3. Grafo — motor de renderização

### 3.1 Desenho
- **Um `CustomPainter` por camada**, cada uma num `RepaintBoundary`:
  1. arestas (inclui trilhos de Lines),
  2. nodes (formas + anéis segmentados),
  3. rótulos,
  4. overlay (seleção, arraste, linha de conexão em criação).
- Repaint dirigido por `Listenable` (`ValueNotifier<GraphFrame>` / `Ticker`), **nunca `setState`** na árvore de widgets.
- Câmera própria (matriz de transformação) com gestos de pan/pinça/toque; não usar `InteractiveViewer` (escala o conteúdo e desfoca texto).
- Batching: arestas neutras num único `Path` por frame; nodes simples via `Canvas.drawRawPoints` em zoom baixo; `Paint` objects reutilizados.

### 3.2 Escala
- **Índice espacial** (grade uniforme, reconstruída por frame em O(n)) para culling por viewport e hit-test de toque/long-press; a quadtree fica só dentro do Barnes–Hut. Para pontos de raio limitado a grade dá o mesmo ganho com código mais simples.
- **Níveis de detalhe (LOD)** por zoom:
  | Zoom | Nodes | Arestas | Rótulos |
  |---|---|---|---|
  | ≥ 0.8 | formas completas + anéis | todas, com cor | visíveis (cache) |
  | 0.4–0.8 | formas completas | todas | só selecionado e foco |
  | < 0.4 | pontos (`drawRawPoints`) | só de Lines visíveis | nenhum |
- **Rótulos**: `Paragraph` cacheado por node (LRU ~500), recriado só ao mudar título/tema.
- O escopo é limitado por nível: um Espaço mostra só os nodes do próprio nível (sub-espaços e pastas aparecem como um node), o que mantém grafos típicos em centenas, não milhares.

### 3.3 Simulação (layout de força)
- **Isolate dedicada e de vida longa** por Espaço aberto (`Isolate.spawn` + `SendPort`).
- Algoritmo: forças de mola (arestas) + repulsão **Barnes–Hut** (O(n log n)) + centralização; resfriamento estilo d3-force (`alpha` decai, para em `alpha < 0.001`).
- Comunicação: posições como `Float32List` via `TransferableTypedData` (sem cópia), no máximo 1 frame por vsync; UI interpola.
- Arrastar um node: a UI envia `pin(id, x, y)`; ao soltar, `unpin` e reaquece (`alpha = 0.3`).
- Layouts árvore/radial calculados na mesma isolate (determinísticos, sem simulação contínua).
- **Warm start**: últimas posições guardadas na tabela de cache do índice (não no vault) → o grafo abre já arrumado e só ajusta.

### 3.4 Metas (Android intermediário, perfil `--profile`, Impeller)
| Cenário | Meta |
|---|---|
| Pan/zoom com 2.000 nodes / 5.000 arestas | 60 fps (frame < 16 ms) |
| Pan/zoom com 10.000 nodes (LOD) | ≥ 45 fps |
| Settle do layout, 500 nodes | < 1,2 s |
| Abrir um Espaço (índice → primeiro frame) | < 300 ms |
| Busca FTS em 10.000 notas | < 50 ms |
| Cold start até a inicial | < 1,5 s |

## 4. Muitos Espaços

- Providers por Espaço são `family` + `autoDispose`: ao sair do Espaço, a isolate da simulação é encerrada e a memória liberada (com `keepAlive` curto de ~30 s para voltar rápido).
- **Prévias do carrossel** são PNGs gerados ao sair de um Espaço (`PictureRecorder` → `toImage` a 2x, ~540×300) e salvos em cache; invalidados quando o Espaço muda. A inicial nunca monta grafos vivos.
- Contagens (notas, Lines) vêm de consultas agregadas do índice.

## 5. Índice (drift)

- `drift_flutter` com `NativeDatabase.createInBackground` → SQLite numa isolate; WAL ligado.
- Tabelas: `files` (path, id, type, parent, mtime, size, title), `props` (file_id, key, value), `tags`, `edges` (from, to, kind: wikilink|canvas, dir, label), `lines`, `line_items` (line_id, file_id, ord), `node_pos_cache` (space_id, file_id, x, y), `notes_fts` (FTS5: title, body).
- Índices: `files(parent)`, `edges(from)`, `edges(to)`, `tags(tag)`, `props(key, value)`, `line_items(line_id, ord)`.
- Lines automáticas = consultas geradas a partir do `filter`/`sort` do `.line.md`.
- Consultas de tela expostas como `Stream` (equivalente ao `Flow` do Room) → a UI reage a mudanças sem recarregar.

## 6. Editor de nota

- `TextField` com `TextEditingController` próprio que sobrescreve `buildTextSpan`: aplica estilos de Markdown (títulos, negrito, itálico, código, links `[[...]]`, tarefas) **mantendo a sintaxe** (marcadores em cor apagada).
- Parse incremental: só as linhas alteradas são reprocessadas; spans cacheados por linha.
- Autocomplete de `[[`: overlay alimentado por consulta FTS de títulos.
- Salvamento: debounce de 500 ms, escrita atômica, atualização do índice.
- Notas muito grandes (>200 KB): desligar estilos inline fora da área visível.

## 7. UI e componentes

- Componentes em `lib/design/components/`, sem lógica de negócio, documentados no Widgetbook com golden tests.
- Tokens em `lib/design/tokens.dart` (`ThemeExtension<LineableTokens>`), 1:1 com o `DESIGN.md`; tema do Espaço aplicado via `Theme` aninhado (accent, fontes, fundo).
- Listas sempre com `ListView.builder`/slivers; widgets `const` onde possível; `select` do Riverpod para reconstruir só o que mudou.
- **Vidro**: `BackdropFilter` só em barras/sheets; usar `BackdropGroup`/blur compartilhado quando a versão do Flutter oferecer, para múltiplas superfícies na mesma tela; durante pan/zoom do grafo o blur das barras é congelado (snapshot); "Reduzir transparência" troca por superfície sólida.
- Imagens: decodificação no tamanho de exibição (`cacheWidth`), thumbnails gerados na importação.

## 8. Medição

- **Vault sintético**: script `tool/gen_vault.dart` gera vaults de 100 / 1.000 / 5.000 / 10.000 notas com links e Lines aleatórios (semente fixa).
- **Benchmarks**: `integration_test` com `traceAction` medindo pan/zoom e abertura de Espaço; relatório de frame times (p50/p90/p99).
- DevTools (Performance / Memory) em modo `--profile`; checagem antes de cada fase de grafo ser dada como pronta.
- CI (GitHub Actions): `analyze` + testes + build APK debug a cada push.
