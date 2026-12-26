// Conteúdo de exemplo. Mesmo modelo do app: arquivos .md com frontmatter, espaços, pastas e Lines.
window.SEED = () => {
  const ph = (n, c) => ({ k: 'ph', n, c }), em = n => ({ k: 'em', n });
  const folders = [
    { id: 'asia', type: 'space', title: 'Ásia 2027', parent: null, accent: '#62C3A0', banner: 'outono', icon: ph('compass', '#62C3A0'), about: 'Roteiro de janeiro e fevereiro, do Japão à China.' },
    { id: 'china', type: 'sub', title: 'China', parent: 'asia', banner: 'entardecer', icon: em('dragon'), about: 'Segunda metade da viagem.' },
    { id: 'refs', type: 'static', title: 'Referências', parent: 'asia', banner: 'vale', icon: ph('map-trifold', '#62C3A0'), about: 'Links, mapas e anotações de apoio.' },
    { id: 'estudos', type: 'space', title: 'Estudos', parent: null, accent: '#E6A65C', banner: 'pinheiros', icon: ph('graduation-cap', '#E6A65C'), about: 'O que estou aprendendo e como se conecta.' },
    { id: 'cozinha', type: 'space', title: 'Cozinha', parent: null, accent: '#E5785A', banner: 'trigo', icon: ph('cooking-pot', '#E5785A'), about: 'Receitas testadas e próximas.' },
    { id: 'leituras', type: 'space', title: 'Leituras', parent: null, accent: '#7FA8D9', banner: 'mar', icon: ph('books', '#7FA8D9'), about: 'Livros lidos, em andamento e na fila.' },
  ];
  const n = (id, title, folder, o = {}) => ({ id, title, folder, banner: null, bmode: null, icon: null, props: {}, links: [], md: '', at: 0, ...o });
  const notes = [
    n('toquio', 'Tóquio', 'asia', { banner: 'cerejeira', at: 60, icon: ph('buildings', '#F0785A'), props: { status: 'Reservado', tags: ['Japão', 'cidade'], data: '2027-01-14', noites: 6, custo: 4200 }, links: [{ to: 'orcamento' }], md:
`Chegada por Haneda no fim da tarde. A base fica em **Asakusa**, perto do rio e longe do barulho de Shibuya.

> [!dica] Comprar o cartão de transporte ainda no aeroporto. Serve para metrô, ônibus e loja de conveniência.

## Antes de sair
- [x] Reservar hotel
- [x] Conferir a [[mala|Mala]]
- [ ] Comprar o passe de trem
- [ ] Baixar mapas offline

## Bairros
| Bairro | Para quê | Dia |
|---|---|---|
| Asakusa | templo e rua de comida | 15 |
| Yanaka | caminhar sem pressa | 16 |
| Shimokitazawa | brechó e discos | 17 |

No quarto dia começa a parte de comida, com a lista de [[ramen|Ramen em Tóquio]].

![[ramen]]

Depois sigo de trem para [[quioto|Quioto]]. A viagem leva ==2 horas e 15 minutos==. O mapa do bairro está em https://maps.google.com/?q=Asakusa e a história em https://pt.wikipedia.org/wiki/Asakusa.` }),
    n('quioto', 'Quioto', 'asia', { banner: 'outono', at: 52, bmode: 'inteiro', icon: null, props: { status: 'Reservado', tags: ['Japão', 'templo'], data: '2027-01-20', noites: 5, custo: 3100 }, md:
`Templos cedo, jardins à tarde. O portão de Fushimi Inari fica aberto a noite toda, então dá para subir antes das sete.

## Roteiro
1. Fushimi Inari ao amanhecer
2. Mercado Nishiki
3. Caminho do Filósofo

> O silêncio do jardim é parte do jardim.

Daqui saio para [[xangai|Xangai]].` }),
    n('ramen', 'Ramen em Tóquio', 'asia', { banner: 'folhas', at: 58, bmode: 'cartao', icon: em('steaming-bowl'), props: { status: 'Ideia', tags: ['Japão', 'comida'], custo: 180 }, links: [{ to: 'toquio', label: 'faz parte de' }], md:
`Cinco casas para testar, da mais leve para a mais forte.

- Shio, em Ebisu
- Shoyu, em Asakusa
- Tsukemen, na estação de Tóquio
- Miso, em Nakano
- Tonkotsu, em Shinjuku

Quero tentar repetir o caldo em casa. Começo pela receita de [[caldo|Caldo de base]].` }),
    n('fuji', 'Trem para o Fuji', 'asia', { banner: 'fuji', at: 44, icon: ph('train-simple', '#6FB1E0'), props: { status: 'Pesquisar', tags: ['Japão', 'transporte'], data: '2027-01-18', custo: 260 }, links: [{ to: 'toquio' }, { to: 'quioto' }], md:
`O lado direito do trem tem a vista, no sentido Quioto. Reservar assento na letra **E**.

O passe está explicado no [[guia-trens|Guia de trens]].` }),
    n('mala', 'Mala', 'asia', { banner: 'estrada', at: 40, icon: ph('suitcase-rolling', '#F2B632'), props: { status: 'Em andamento', tags: ['preparo'] }, links: [{ to: 'orcamento' }], md:
`Inverno seco, entre 0 e 10 graus. Uma mala média e uma mochila.

- [x] Casaco
- [x] Adaptador de tomada
- [ ] Segunda pele
- [ ] Remédios` }),
    n('orcamento', 'Orçamento', 'asia', { at: 55, icon: ph('wallet', '#62C3A0'), props: { status: 'Em andamento', tags: ['preparo'], custo: 14800 }, links: [{ to: 'xangai' }], md:
`Total previsto de 14.800 reais, sem as passagens.

| Item | Valor |
|---|---|
| Hotéis | 7.300 |
| Trens | 2.100 |
| Comida | 3.600 |
| Passeios | 1.800 |` }),
    n('visto', 'Visto da China', 'asia', { at: 33, icon: ph('identification-card', '#E5785A'), props: { status: 'Pesquisar', tags: ['preparo', 'China'], data: '2026-12-30' }, links: [{ to: 'xangai' }, { to: 'mala' }], md: `Conferir prazo e documentos com o consulado antes do dia 30.` }),
    n('jardins', 'Jardins de pedra', 'asia', { at: 22, icon: ph('flower-lotus', '#C98BB0'), props: { status: 'Ideia', tags: ['Japão', 'templo'] }, links: [{ to: 'quioto', label: 'fica em' }], md: `Ryoan-ji abre às oito. Quinze pedras, e nunca dá para ver todas ao mesmo tempo.` }),
    n('frases', 'Frases úteis', 'asia', { at: 18, icon: ph('translate', '#C9CBD0'), props: { tags: ['preparo'] }, links: [{ to: 'toquio' }, { to: 'refs' }], md: `- Sumimasen: com licença\n- Onegaishimasu: por favor\n- Xièxie: obrigado` }),
    n('fotos', 'Fotos para tentar', 'asia', { at: 12, icon: ph('camera', '#C9CBD0'), props: { status: 'Ideia', tags: ['foto'] }, links: [{ to: 'fuji' }, { to: 'jardins' }], md: `Luz baixa em Asakusa, neblina em Quioto, reflexo no Bund.` }),
    n('xangai', 'Xangai', 'china', { banner: 'entardecer', at: 48, icon: null, props: { status: 'Pesquisar', tags: ['China', 'cidade'], data: '2027-01-27', noites: 4, custo: 2400 }, md: `O Bund à noite, do lado de cá do rio. Depois, trem rápido para [[pequim|Pequim]].` }),
    n('pequim', 'Pequim', 'china', { banner: 'serra', at: 46, icon: null, props: { status: 'Pesquisar', tags: ['China', 'cidade'], data: '2027-02-01', noites: 6, custo: 2700 }, links: [{ to: 'xangai', label: 'trem rápido' }], md: `Muralha em Mutianyu, com menos gente. Volto a tempo do [[ano-novo|Ano Novo Chinês]].` }),
    n('ano-novo', 'Ano Novo Chinês', 'china', { banner: 'floresta', at: 50, icon: em('red-envelope'), props: { status: 'Reservado', tags: ['China', 'cultura'], data: '2027-02-06' }, links: [{ to: 'xangai' }], md: `Em 2027 cai em 6 de fevereiro e abre o ano da Cabra.\n\n> [!dica] Muita coisa fecha na semana. Reservar restaurante antes.\n\nAssistir às lanternas em [[pequim|Pequim]].` }),
    n('guia-trens', 'Guia de trens', 'refs', { banner: 'fuji', at: 30, icon: ph('train-simple', '#6FB1E0'), props: { tags: ['transporte'] }, md: `Horários, passes e como reservar assento.` }),
    n('mapas', 'Mapas offline', 'refs', { banner: 'vale', at: 28, icon: ph('map-pin', '#FF7A6E'), props: { tags: ['preparo'] }, md: `Baixar Tóquio, Quioto, Xangai e Pequim.` }),
    n('apps', 'Aplicativos', 'refs', { at: 16, icon: ph('sparkle', '#C9CBD0'), props: { tags: ['preparo'] }, md: `Tradução, metrô e pagamento.` }),

    n('grafos', 'Grafos', 'estudos', { banner: 'pinheiros', at: 57, icon: null, props: { status: 'Em andamento', tags: ['matemática'] }, md: `Vértices, arestas e o que dá para concluir da forma.\n\nBase para entender [[forcas|Layout por forças]].` }),
    n('forcas', 'Layout por forças', 'estudos', { at: 42, icon: ph('atom', '#E6A65C'), props: { status: 'Em andamento', tags: ['matemática', 'código'] }, links: [{ to: 'flutter' }], md: `Cada nota repele as outras e cada ligação puxa como mola.` }),
    n('flutter', 'Flutter', 'estudos', { at: 38, icon: ph('code', '#6FB1E0'), props: { status: 'Em andamento', tags: ['código'] }, md: `Tudo é widget. Começo pela [documentação](https://docs.flutter.dev/) e pelo código em https://github.com/flutter/flutter quando algo não fica claro.

As animações do mapa saem de [[forcas|Layout por forças]], e a letra segue o que está em [[tipografia]]. O desenho das telas fica em https://www.figma.com/design/lineable e o orçamento de tempo em [horas.xlsx](anexos/horas.xlsx).

![[https://github.com/flutter/flutter]]

![[forcas]]

Falta escrever [[Testes de tela]].` }),
    n('markdown', 'Markdown', 'estudos', { at: 26, icon: ph('notebook', '#C9CBD0'), props: { status: 'Pronto', tags: ['código'] }, links: [{ to: 'flutter' }, { to: 'tipografia' }], md: `Texto simples que vira página.` }),
    n('tipografia', 'Tipografia', 'estudos', { banner: 'copas', at: 36, bmode: 'inteiro', icon: null, props: { status: 'Pronto', tags: ['design'] }, md: `Peso, tamanho e espaço criam a ordem de leitura.` }),
    n('mapas-mentais', 'Mapas mentais', 'estudos', { at: 14, icon: ph('brain', '#C98BB0'), props: { status: 'Ideia', tags: ['design'] }, links: [{ to: 'grafos' }], md: `Primo distante do grafo: só tem um centro.` }),

    n('pao', 'Pão de fermentação lenta', 'cozinha', { banner: 'trigo', at: 54, icon: null, props: { status: 'Pronto', tags: ['massa'], nota: 5 }, md: `Dezoito horas na geladeira mudam tudo.\n\n1. Misturar\n2. Dobrar quatro vezes\n3. Geladeira\n4. Forno bem quente` }),
    n('caldo', 'Caldo de base', 'cozinha', { at: 41, icon: em('cooking'), props: { status: 'Em andamento', tags: ['comida'], nota: 4 }, links: [{ to: 'ramen' }, { to: 'pimenta' }], md: `Doze horas em fogo baixo.` }),
    n('pimenta', 'Óleo de pimenta', 'cozinha', { at: 24, icon: em('hot-pepper'), props: { status: 'Pronto', tags: ['comida'], nota: 5 }, md: `Óleo a 130 graus, em três etapas.` }),
    n('fermento', 'Fermento natural', 'cozinha', { at: 35, icon: ph('drop', '#E9C46A'), props: { status: 'Em andamento', tags: ['massa'] }, links: [{ to: 'pao', label: 'usado em' }], md: `Alimentar todo dia, no mesmo horário.` }),

    n('mar', 'O velho e o mar', 'leituras', { banner: 'mar', at: 49, icon: null, props: { status: 'Pronto', tags: ['romance'], nota: 5 }, md: `Frases curtas, e tudo o que importa fica embaixo da água.` }),
    n('duna', 'Duna', 'leituras', { banner: 'dunas', at: 47, bmode: 'inteiro', icon: null, props: { status: 'Em andamento', tags: ['ficção'] }, links: [{ to: 'mar' }], md: `Ecologia, política e deserto.` }),
    n('fila', 'Fila de leitura', 'leituras', { at: 20, icon: ph('book-open', '#7FA8D9'), props: { tags: ['lista'] }, links: [{ to: 'mar' }, { to: 'duna' }], md: `- [ ] Um livro sobre mapas\n- [ ] Um livro de contos` }),
  ];
  const lines = [
    { id: 'roteiro', title: 'Roteiro', space: 'asia', color: '#3E9BE9', nodes: ['toquio', 'fuji', 'quioto', 'xangai', 'pequim', 'ano-novo'] },
    { id: 'preparo', title: 'Preparo', space: 'asia', color: '#F0A43A', nodes: ['orcamento', 'visto', 'mala', 'frases'] },
    { id: 'comer', title: 'Comer', space: 'asia', color: '#E5588A', nodes: ['toquio', 'ramen'] },
    { id: 'trilha', title: 'Do grafo ao app', space: 'estudos', color: '#46A758', nodes: ['grafos', 'forcas', 'flutter', 'markdown'] },
    { id: 'pao-l', title: 'Pão de domingo', space: 'cozinha', color: '#F0A43A', nodes: ['fermento', 'pao'] },
  ];
  const props = [
    { id: 'status', name: 'Status', type: 'select', opts: [['Ideia', '#8E9AAB'], ['Pesquisar', '#E6A65C'], ['Em andamento', '#3E9BE9'], ['Reservado', '#62C3A0'], ['Pronto', '#46A758']] },
    { id: 'tags', name: 'Tags', type: 'multi', opts: [] },
    { id: 'data', name: 'Data', type: 'date' },
    { id: 'custo', name: 'Custo', type: 'number' },
    { id: 'noites', name: 'Noites', type: 'number' },
    { id: 'nota', name: 'Avaliação', type: 'rating' },
  ];
  const desc = {
    toquio: 'Seis noites, com base em Asakusa', quioto: 'Templos cedo, jardins à tarde', ramen: 'Cinco casas, da mais leve à mais forte', fuji: 'Sentar do lado direito', mala: 'Inverno seco, uma mala média',
    orcamento: 'Tudo em reais, sem as passagens', xangai: 'O Bund à noite', pequim: 'Muralha e centro antigo', 'ano-novo': 'Cidade cheia, reservar antes', grafos: 'Vértices, arestas e o que a forma diz', pao: 'Dezoito horas na geladeira', mar: 'Hemingway', duna: 'Frank Herbert', tipografia: 'Peso, tamanho e espaço', markdown: 'Todas as marcas e como elas aparecem', forcas: 'Molas e repulsão',
  };
  notes.forEach(x => { x.desc = desc[x.id] || ''; });
  /* Uma nota com todas as marcas, para comparar o texto e o desenho. */
  notes.find(x => x.id === 'markdown').md = [
    'Tudo o que o Lineable entende, com o desenho de cada marca. No menu da nota, Editar com as marcas mostra o texto por trás.',
    '# Títulos', '## Segundo nível', '### Terceiro nível', '#### Quarto nível', '##### Quinto nível', '###### Sexto nível',
    '## Texto', '**Negrito**, *itálico*, ***os dois***, <u>sublinhado</u>, ~~riscado~~, ==marca-texto==, `código`, H~2~O, x^2^ e a tecla <kbd>Enter</kbd>. Uma tag no meio da frase: #design. Uma nota de rodapé[^1].',
    '## Ligações', 'Uma nota vira [[tipografia]], e dá para apontar para uma parte dela: [[toquio#Bairros]]. Um site vira https://pt.wikipedia.org/wiki/Markdown, ou com nome próprio, [guia rápido](https://www.markdownguide.org/cheat-sheet/). Um arquivo vira [resumo.pdf](anexos/resumo.pdf), e um contato, [Escrever](mailto:oi@exemplo.com).', '![[grafos]]', '![[https://www.youtube.com/watch?v=lineable]]',
    '## Listas', '- Ponto\n  - Dentro\n    - Mais dentro\n- Outro ponto', '* Anel, para itens soltos', '+ Mais, para somar pontos a favor', '1. Primeiro\n   1. Parte a\n   2. Parte b\n2. Segundo',
    '- [ ] A fazer\n- [/] Fazendo\n- [x] Feita\n- [!] Importante\n- [-] Cancelada',
    '## Citação e destaques', '> Escrever é cortar palavras.\n> — Autor desconhecido', '> [!nota] Um detalhe para lembrar.', '> [!dica] Um atalho que ajuda.', '> [!atencao] Algo para conferir antes.', '> [!perigo] Algo que não tem volta.', '> [!pergunta] Uma dúvida em aberto.', '> [!feito] Resolvido.', '> [!exemplo]- Toque para abrir\n> Este destaque começa recolhido.',
    '## Código e tabela', '```dart\n// Uma nota vira um nó\nfinal no = Node(nota.id, raio: 24);\ngrafo.add(no);\n```', '| Marca | Uso | Vezes |\n| --- | :---: | ---: |\n| Título | ordem | 12 |\n| Lista | passos | 8 |',
    '## Imagem e divisórias', '![A mesma forma em outro tamanho](copas)', '---', 'Linha acima, pontos abaixo.', '***', 'E um respiro, sem traço.', '___', 'Fim.', '[^1]: Toque no número para vir até aqui.',
  ].join('\n\n');
  const web = {
    'https://docs.flutter.dev/': { t: 'Documentação do Flutter' }, 'https://github.com/flutter/flutter': { t: 'flutter/flutter', d: 'Código do Flutter, para criar apps de celular, web e computador.' }, 'https://www.figma.com/design/lineable': { t: 'Telas do Lineable' },
    'https://maps.google.com/?q=Asakusa': { t: 'Asakusa' }, 'https://www.youtube.com/watch?v=lineable': { t: 'Como organizar notas em grafo', d: 'Vídeo de exemplo, 12 minutos.' },
  };
  return { folders, notes, lines, props, web };
};
