# Lineable — Especificação do MVP

> Documento vivo. Fonte das decisões de produto e arquitetura. Decisões visuais ficam em [`DESIGN.md`](../DESIGN.md).

## 1. Visão

App mobile de notas focado em **relacionamentos**. Não compete com Notion/Obsidian: o diferencial é poder ter, na mesma interface, **grafos de conhecimento, timelines e anotações soltas**, e "focar" caminhos (Lines) dentro de um grafo.

## 2. Glossário

| Termo | Definição |
|---|---|
| **Vault** | Pasta raiz onde vivem todos os arquivos do usuário. Fonte da verdade. |
| **Espaço** | Board de nível raiz: um grafo de nodes. Fisicamente, uma pasta no vault. |
| **Sub-espaço** | Um Espaço dentro de outro. Aparece como node; ao tocar, **abre em tela cheia** (é outro espaço, não um cluster recolhido). |
| **Pasta Estática** | Diretório. Aparece como node; ao tocar, abre uma **lista** (estilo diretório do Confluence). Seu conteúdo não aparece solto no grafo pai. |
| **Nota** | Arquivo `.md` com frontmatter YAML. |
| **Node** | Representação visual de uma nota, pasta estática, sub-espaço ou referência no grafo. |
| **Referência** | Node que aponta para uma nota cuja "casa" (pasta física) é outro Espaço. |
| **Conexão** | Aresta entre dois nodes. Não-direcionada por padrão; direção e rótulo opcionais. |
| **Line** | Sequência ordenada e nomeada de nodes dentro de um Espaço, com cor. Pode ser **manual** ou **automática** (regra). |
| **Foco** | Modo de visualização de uma Line: destaque no grafo ou visão de timeline. |

## 3. Modelo de dados (vault)

### 3.1 Princípios
- **Os arquivos `.md` são a fonte da verdade.** Formato compatível com Obsidian sempre que possível.
- **SQLite (drift) é apenas índice/cache**, descartável e reconstruível a partir do vault. Nunca é editado diretamente.
- MVP: vault em **diretório interno do app**. Todo acesso a arquivos passa por uma interface única (`VaultStorage`) para permitir trocar por pasta do usuário (SAF) depois.

### 3.2 Estrutura no disco
```
vault/
├── _assets/                     # imagens (banners, avatares) copiadas para cá
├── estudos/                     # Espaço
│   ├── _meta.md                 # metadados da pasta (tipo, tema, layout…)
│   ├── ano-novo-chines.md       # nota (nome do arquivo = id)
│   ├── viagem-2026.line.md      # Line
│   ├── faculdade/               # Sub-espaço
│   │   └── _meta.md
│   └── referencias/             # Pasta Estática
│       └── _meta.md
└── trabalho/
    └── _meta.md
```

### 3.3 Nota
- **Nome do arquivo = id.** Gerado como slug do título na criação (`Ano Novo Chinês` → `ano-novo-chines`, colisão → `-2`). Não acompanha mudanças de título. Pode ser alterado pelo usuário (avançado): renomeia o arquivo e reescreve todas as referências.
- Cada nota tem uma **pasta casa** (onde o arquivo mora). Em outros Espaços aparece como **referência**.

Frontmatter — chaves reservadas:

| Chave | Tipo | Descrição |
|---|---|---|
| `title` | string | **Obrigatória.** Nome exibido. Fallback: id. |
| `type` | string | `note` (padrão), `line`, ou tipo de pasta em `_meta.md`. |
| `icon` | string | Emoji ou caminho em `_assets/`. |
| `banner` | string | Caminho em `_assets/`. |
| `avatar` | string | Caminho em `_assets/`. |
| `shape` | enum | Override do formato do node (vale em qualquer Espaço). |
| `color` | string | Cor do node (hex). |
| `tags` | list | Tags. |
| `date` | date | Data (usada em ordenação de Lines). |
| `links` | list | Conexões desenhadas no canvas: `[id]` ou `[{to: id, dir: out, label: "causa"}]`. |

**Qualquer outra chave é propriedade livre** — exibida/editável na seção "Propriedades" e usável em filtros de Lines automáticas.

Exemplo:
```markdown
---
title: Ano Novo Chinês
icon: 🧧
tags: [cultura, viagem]
date: 2026-02-17
links:
  - festival-das-lanternas
  - { to: viagem-2026-china, dir: out, label: "inspirou" }
status: lendo
---
Texto em Markdown com link [[festival-das-lanternas|Festival das Lanternas]].
```

### 3.4 Conexões
Duas fontes, unificadas no índice:
1. **Wikilinks no corpo**: o editor sugere por título (`[[Ano N…`) e grava `[[id|Título]]`.
2. **Desenhadas no canvas**: gravadas em `links:` no frontmatter da nota de origem.

Não-direcionadas por padrão; `dir` e `label` opcionais. MVP: só entre nodes do mesmo nível (sem cruzar sub-espaços).

### 3.5 Pastas (`_meta.md`)
```yaml
---
type: subspace            # space | subspace | static
title: Faculdade
icon: 🎓
banner: _assets/faculdade.jpg
layout: force             # force | tree | radial
shapes: { note: circle, static: rounded-square, subspace: hexagon, reference: circle }
theme:
  accent: "#7C5CFF"
  font: { heading: Literata, body: Inter }
  background: _assets/bg.jpg   # ou gradiente
  linePalette: ["#E53935", "#1E88E5", "#43A047"]
---
Descrição da pasta em Markdown (editável como uma nota).
```
- **Sub-espaços herdam o tema do pai**, a menos que definam o seu.
- Fontes: conjunto curado (~10) empacotado no app no MVP.

### 3.6 Lines (`*.line.md`)
```yaml
---
type: line
title: Viagem 2026
color: "#E53935"
mode: manual              # manual | auto
nodes: [nota-a, nota-b, nota-c]   # manual: ordem definida pelo usuário
sort: manual              # manual | date | <propriedade>
# auto:
# filter: { tag: faculdade }      # MVP: filtro por tag ou campo do frontmatter
# sort: date
---
Descrição opcional.
```
- Um arquivo por Line, na pasta do Espaço. Notas não sabem de quais Lines participam (o índice calcula).
- Um node pode estar em várias Lines.

### 3.7 Formato do node — resolução
`shape` da nota → `shapes[tipo]` do `_meta.md` do Espaço → padrão do app.
Conjunto fixo: círculo, quadrado arredondado, hexágono, losango, triângulo, estrela.

## 4. Grafo e Lines (comportamento)

- **Layout automático**; posições **não são persistidas**. Arrastar move temporariamente e o grafo se reorganiza. Layouts: **força** (padrão), **árvore**, **radial** — escolha salva por Espaço (`layout`).
- **Cores das Lines**:
  - arestas entre nodes consecutivos de uma Line na cor dela; várias Lines no mesmo par → linhas paralelas (estilo mapa de metrô);
  - node com **anel segmentado**, um segmento por Line (máx. ~4, depois "+n");
  - sem foco: usuário escolhe quais Lines ficam visíveis; com foco: só a Line focada colorida, resto esmaecido.
- **Foco**: destaque in-place por padrão + botão "ver como timeline" (vertical) com reordenação conforme `sort`.
- **Gestos**: pinça = zoom; arrastar vazio = pan; toque no node = abrir; long-press = menu (conectar, adicionar a Line, formato, apagar); arrastar node = mover temporário; conectar via long-press ou arrastar a partir da borda do node.

## 5. Telas

1. **Inicial** (layout **Carrossel**, rodada 2) — título "Espaços" + busca e perfil no topo; carrossel horizontal de cartões de Espaço com prévia do grafo e cores das Lines; abaixo, lista de notas com filtros (Recentes, Soltas, Fixadas); botão flutuante "Criar" centralizado que abre bottom sheet (Espaço, Nota, Line).
2. **Espaço** (rodada 4) — grafo em tela cheia; top bar de vidro (voltar, breadcrumb, alternar grafo/lista, ⋯); barra flutuante inferior com chips de Lines (toque = foco), botão de layout, busca no espaço e "+" metálico. Tela reutilizada para Sub-espaços.
   - **Foco na Line**: demais nodes a 25%, nodes da Line numerados na cor dela; cartão de vidro no topo "Foco: <Line> · n nodes" com botão **Timeline** e ×; ao tocar um node, cartão inferior com resumo e "Abrir".
   - **Timeline**: vertical, trilho na cor da Line, data à esquerda, cartões das notas, alternar ordem Manual/Por data, ações "Ver no grafo" e "Adicionar nota".
3. **Nota** (layout **Documento**, rodada 3) — banner (opcional) com top bar de vidro sobreposta → ícone metálico + título cromado → chips de propriedades (colapsável, "+n") → corpo → cartões de conexões. Sempre editável: **Markdown com live preview**; barra de formatação de vidro acima do teclado ao editar. Aberta a partir de uma Line, mostra navegação anterior/próxima na cor da Line.
4. **Pasta Estática** (rodada 4) — mesmo cabeçalho da Nota (banner, ícone, título), descrição do `_meta.md`, lista de filhos (pastas, sub-espaços, notas) com ordenação, botão "Criar aqui".
5. **Sheet Criar** (rodada 4) — bottom sheet de vidro: tipo (Nota/Espaço/Line), título com foco, "Salvar em", "Conectar a", botão metálico.
6. **Ajustes** — Aparência (tema, reduzir transparência, textura, layout padrão), Vault (local, reconstruir índice), Sobre.

Navegação por pilha (sem bottom navigation), breadcrumb no topo, FAB de criação. Ações secundárias em **bottom sheets**.

## 6. Stack técnica

| Papel | Escolha | Equivalente Android |
|---|---|---|
| Estado / DI | Riverpod | ViewModel + StateFlow + Hilt |
| Navegação | go_router | Navigation Compose |
| Índice | drift (SQLite) | Room |
| Frontmatter | `yaml` + parser próprio | — |
| Grafo | `CustomPainter` + simulação de força própria | Canvas |
| Markdown | editor próprio com live preview | — |
| UI base | `shad` (primitivos) + tokens próprios (`ThemeExtension`) | Material theme |

### Estrutura de código
```
lib/
├── app/                 # bootstrap, router, tema raiz
├── design/              # tokens (ThemeExtension), componentes próprios (glass, metal)
├── data/
│   ├── vault/           # VaultStorage (interface) + impl de arquivos, parser de frontmatter
│   └── index/           # drift: schema, DAOs, indexador
├── domain/              # modelos (Note, Folder, Line, Edge), regras (resolução de shape, ids)
└── features/
    ├── home/
    ├── space/           # tela do espaço + grafo
    ├── graph/           # simulação, layouts, painter
    ├── line/
    ├── note/            # editor
    └── folder/
```

## 7. Plataformas

Código multiplataforma (sem plugins exclusivos de Android). **Builds e testes só em Android** no MVP — iOS exige macOS/Xcode e conta Apple; fica para quando houver Mac ou CI com macOS.

## 8. Escopo

**Entra no MVP**: vault interno, índice drift, Espaços / Sub-espaços / Estáticas, notas com frontmatter (title, icon, banner, avatar, tags, propriedades), conexões por wikilink e canvas, 3 layouts, Lines manuais e automáticas com cores, foco (destaque + timeline), formatos de node em 3 níveis, tema por Espaço, busca, Android, claro e escuro (seguindo o sistema).

**Depois**: sync/nuvem, pasta escolhida pelo usuário (SAF), expandir sub-espaço in-place, conexões entre níveis, formatos customizados, limpeza de `_assets`, iOS/desktop, export/import zip, Google Fonts sob demanda, estilo de traço "à mão".

## 9. Design (resumo; detalhes em `DESIGN.md`)

- Direção visual própria: clean, **escuro premium** (referência Linear), **glassmorphism e metálico**.
- Vidro (`BackdropFilter`) só em superfícies flutuantes (sheets, top bar, FAB, menus); nunca em nodes/listas. Opção "reduzir transparência".
- App neutro; cores vibrantes e fontes definidas pelo usuário por Espaço.
- Grafo geométrico/limpo.
- Definição visual via rodadas de protótipo em HTML (3 variações por rodada), baseadas em referências de produtos elogiados por designers.

## 10. Próximos passos

1. ~~Spec~~ (este documento)
2. ~~Renomear pacote para `lineable` / `com.megueutu.lineable`~~ · renomear repo no GitHub
3. Rodadas de protótipo HTML → `DESIGN.md` + `lib/design/tokens.dart`
4. Plano de implementação em etapas
