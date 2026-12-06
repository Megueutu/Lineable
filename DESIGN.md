# Lineable — DESIGN.md

> Fonte da verdade visual. O código espelha este arquivo em `lib/design/tokens.dart` (`ThemeExtension`). Ao mudar um valor aqui, mude lá — e vice-versa.
> Direção aprovada: **Metal escovado** (rodada 1, variante B). Referências: Linear (neutros, densidade, tipografia apertada), Vercel/Geist (escala de cinzas, bordas 1px), Raycast (vidro e superfícies flutuantes), hardware Apple (alumínio anodizado/escovado).

## 1. Princípios

1. **Neutro por padrão, vibrante por escolha.** O app é grafite e metal; a cor viva vem do usuário (accent do Espaço e cores das Lines).
2. **Metal é pontuação, não texto.** Use em poucos lugares para marcar o que importa.
3. **Elevação por luz, não por sombra.** Superfícies elevadas ganham uma borda em gradiente que simula reflexo; sombra só no que flutua.
4. **Vidro só no que flutua** (top bar, dock, sheets, menus, seletor de Lines). Nunca em nodes, listas ou cartões.
5. **Conteúdo primeiro.** Nada de saudações ou decoração acima da dobra; a tela abre no que o usuário veio buscar.

## 2. Cor

### 2.1 Neutros — tema escuro (padrão)
| Token | Valor | Uso |
|---|---|---|
| `bg.top` | `#111214` | Topo do gradiente de fundo |
| `bg.bottom` | `#0A0A0B` | Base do gradiente (a partir de 60%) |
| `surface.1` | `#101113` | Cartão (base do gradiente) |
| `surface.2` | `#17181B` | Cartão (topo do gradiente), inputs |
| `surface.3` | `#1F2024` | Hover/pressed, chips |
| `glass.fill` | `rgba(24,25,28,0.78)` | Dock, sheets |
| `glass.bar` | `rgba(17,18,20,0.55)` | Top bar |
| `border.subtle` | `rgba(255,255,255,0.06)` | Divisores de lista |
| `border.default` | `rgba(255,255,255,0.08)` | Bordas de botões/inputs |
| `text.primary` | `#F4F4F5` | Texto principal |
| `text.secondary` | `#9A9DA3` | Metadados, labels |
| `text.tertiary` | `#6B6F76` | Texto auxiliar, ícones inativos |
| `node.fill` | `#1A1B1E` | Preenchimento de nodes |

### 2.2 Neutros — tema claro ("Alumínio")
| Token | Valor |
|---|---|
| `bg.top` / `bg.bottom` | `#F7F7F8` / `#EEEEF0` |
| `surface.1` / `surface.2` / `surface.3` | `#FFFFFF` / `#FAFAFB` / `#F0F0F2` |
| `glass.fill` / `glass.bar` | `rgba(255,255,255,0.72)` / `rgba(247,247,248,0.6)` |
| `border.subtle` / `border.default` | `rgba(0,0,0,0.06)` / `rgba(0,0,0,0.09)` |
| `text.primary` / `secondary` / `tertiary` | `#111214` / `#5E6168` / `#8C8F96` |
| `node.fill` | `#FFFFFF` |

### 2.3 Metal
| Token | Valor | Uso |
|---|---|---|
| `metal.chrome` | `linear(180°, #FFFFFF 0%, #C9CBD0 45%, #7E828A 55%, #E6E7EA 100%)` | Texto display (≥24px), logo-texto |
| `metal.button` | `linear(180°, #FAFAFB 0%, #C9CBD0 50%, #A9ACB2 51%, #E4E5E8 100%)` + `inset 0 1px 0 #FFF` | Botão primário (texto `#111214`) |
| `metal.badge` | `linear(145°, #F2F3F5 0%, #9EA2A9 48%, #5D6168 52%, #D7D9DD 100%)` | Ícone do app, avatares sem imagem |
| `metal.edge` | `linear(160°, rgba(255,255,255,.35), rgba(255,255,255,.04) 40%, rgba(255,255,255,.18) 100%)` | Borda 1px de cartões |
| `metal.edge.strong` | `linear(160°, rgba(255,255,255,.40), rgba(255,255,255,.05) 50%, rgba(255,255,255,.20))` | Borda de superfícies flutuantes |
| `metal.dot` | `linear(145°, #E6E7EA, #7E828A)` | Marcadores neutros |

No tema claro, `metal.edge` usa `rgba(0,0,0,…)` com os mesmos stops e `metal.chrome` escurece (`#2A2C30 → #6B6F76 → #1A1B1E`).

### 2.4 Accent (do usuário)
- Padrão do app: `#C9CBD0` (prata). Cada Espaço sobrescreve com `theme.accent` no `_meta.md`.
- Usos do accent: node selecionado, Line ativa (quando sem cor própria), indicador de foco, link.
- Accent com brilho: marcadores ativos podem usar `box-shadow: 0 0 10px <accent>`.
- Paleta sugerida de Lines (o usuário pode trocar): `#E5484D #F76B15 #FFC53D #46A758 #12A594 #0090FF #6E56CF #D6409F #8E8C99 #C9CBD0`.

## 3. Tipografia

| Token | Fonte | Tamanho / altura / peso / tracking |
|---|---|---|
| `display` | Inter Tight | 32 / 1.1 / 600 / -0.035em (pode usar `metal.chrome`) |
| `title.l` | Inter Tight | 24 / 1.15 / 600 / -0.03em |
| `title.m` | Inter Tight | 18 / 1.2 / 600 / -0.02em |
| `body.l` | Inter | 15 / 1.45 / 500 / -0.01em |
| `body` | Inter | 14 / 1.45 / 400 / -0.01em |
| `label` | Inter | 13 / 1.3 / 500 / 0 |
| `caption` | Inter | 12 / 1.3 / 400 / 0 |
| `overline` | Inter | 12 / 1.2 / 600 / +0.1em, MAIÚSCULAS, `text.secondary` |
| `mono` | JetBrains Mono | 13 / 1.5 / 400 (código, ids) |

O corpo da nota usa a fonte do Espaço (`theme.font.body`), com Inter como padrão.

## 4. Espaço, raio, tamanho

- **Grade de 4pt.** Espaçamentos: `4 8 12 16 20 24 32 40`.
- Margem lateral das telas: `20`. Gap entre seções: `24–28`. Gap em grid de cartões: `10`.
- **Raios:** `sm 8` (chips, ícones), `md 12` (botões, inputs), `lg 16` (cartões), `xl 22` (sheets, dock), `full` (pílulas, avatares).
- Alvos de toque ≥ `44`. Altura de botão `46`; ícone-botão `44×44`.
- Ícones: traço `1.8`, tamanho `18` (UI) / `16` (inline). Família: Lucide (pacote `lucide_icons_flutter`).

## 5. Superfícies

| Superfície | Receita |
|---|---|
| **Fundo** | gradiente `bg.top → bg.bottom` + textura escovada (listras verticais 1px a cada 3px, `rgba(255,255,255,0.012)`) |
| **Cartão** | borda 1px `metal.edge` (wrapper com padding 1px) + fundo `linear(180°, surface.2, surface.1)`, raio `lg` |
| **Linha de lista** | sem fundo, divisor `border.subtle` |
| **Botão primário** | `metal.button`, raio `md`, texto `#111214` 600 |
| **Botão secundário** | `linear(180°, rgba(255,255,255,.06), rgba(255,255,255,.01))` + `border.default` |
| **Botão fantasma** | transparente, ícone `text.secondary` |
| **Flutuante (dock, sheet, menu)** | vidro: `blur(24) saturate(150%)`, fundo `glass.fill`, borda `metal.edge.strong`, sombra `0 14px 44px rgba(0,0,0,.6)`, raio `xl` |
| **Top bar** | vidro com `glass.bar` e borda inferior `border.default` |

Flutter: vidro = `ClipRRect` + `BackdropFilter(ImageFilter.blur(24,24))`. Borda em gradiente = `Container` externo com `gradient` + padding 1 + `Container` interno. A opção **"Reduzir transparência"** troca vidro por `surface.2` sólido e desliga a textura.

## 6. Grafo

- Nodes: preenchimento `node.fill`, contorno 1.4–1.6px. Neutro: `rgba(255,255,255,.35)`; em Line: cor da Line; selecionado: accent + halo (`0 0 12px accent`).
- Arestas: 1.2px `rgba(255,255,255,.16)`; arestas de Line: 1.8px na cor da Line; múltiplas Lines no mesmo par → paralelas com 3px de offset.
- Anel de Lines: segmentos de 2px ao redor do node, gap de 2° entre segmentos, máx. 4 (+n).
- Esmaecido (fora do foco): opacidade `0.25`.
- Rótulo do node: `caption`, `text.secondary`, abaixo do node; aparece com zoom ≥ 0.8 ou ao selecionar.
- Formatos (Q27 da spec) desenhados com o mesmo traço; tamanho base 28px (nota), 34px (pastas).

## 7. Movimento

| Token | Valor | Uso |
|---|---|---|
| `fast` | 160ms `easeOutCubic` | hover, press, toggles |
| `base` | 240ms `easeOutCubic` | troca de tela, expandir |
| `sheet` | spring (damping 0.85, stiffness 300) | bottom sheets |
| `graph` | simulação contínua, settle < 1.2s | layout do grafo |
| `focus` | 320ms `easeInOutCubic` | entrar/sair do foco de Line |

Press: escala `0.98` + `surface.3`. Sem animações decorativas em loop.

## 8. Componentes (catálogo inicial)

`AppBackground`, `GlassBar`, `GlassSheet`, `MetalCard`, `MetalButton` (primary/secondary/ghost/icon), `Dock`, `SpaceCard` (com mini-grafo), `NoteRow`, `LineChip`, `PropertyRow`, `Breadcrumb`, `SearchField`, `NodeShape`.

Base de primitivos: pacote `shad` (popover, select, toast, input), sempre envolto pelos nossos componentes — telas nunca importam `shad` diretamente.

## 9. Personalização pelo usuário

Sobrescrevíveis por Espaço (`_meta.md` → `theme`): `accent`, `font.heading`, `font.body`, `background` (imagem ou gradiente atrás do vidro), `linePalette`. Sub-espaços herdam. Nunca sobrescrevíveis: neutros, metal, raios, movimento (garantem a identidade do app).

## 10. Não fazer

- Texto corrido com gradiente metálico.
- Vidro sobre o canvas do grafo em movimento (só nas barras/sheets que flutuam sobre ele).
- Sombras em cartões; bordas coloridas à esquerda; emojis como ícones de UI (emoji só como `icon` escolhido pelo usuário).
- Mais de um botão `metal.button` visível por tela.
