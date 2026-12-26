# Protótipo da interface

HTML para decidir a interface antes de escrever Dart. Não é código do app.

- **Fluxo principal**: a versão que vale. Recebe as mudanças aprovadas.
- **Sugestões**: alternativas da mesma tela. "Usar" troca no fluxo, só no navegador de quem tocou. Para virar padrão, muda em `opts` no `app.js`.
- **Apontamentos**: cada pedido e onde foi resolvido.

Abrir: `python3 -m http.server` nesta pasta. Decisões em [ENTREVISTA.md](ENTREVISTA.md).

| Arquivo | O que tem |
|---|---|
| `data.js` | notas, espaços e Lines de exemplo |
| `graph.js` | física, relevo, desenho dos nodes e gestos |
| `md.js` | Markdown para blocos e de volta |
| `app.js`, `app.css` | telas e painéis |
| `tools/` | geram as imagens e o `icons.js` |

Ícones: Phosphor (MIT). Emojis: Fluent Emoji, Microsoft (MIT). Fontes: Montserrat, JetBrains Mono e as sete da tentativa Fonte (OFL, em `fonts/`). Fotos: Unsplash, lista em `img/FOTOS.md`.
