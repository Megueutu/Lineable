# Autoentrevista da interface

Método: [grill-me](https://github.com/mattpocock/skills) do Matt Pocock. A skill pede para entrevistar a pessoa em rodadas. A pedido, as respostas foram dadas aqui mesmo, usando os apontamentos, a `docs/spec.md` e o código atual. Vale como decisão até você dizer o contrário.

## Rodada 1: o que o app é

**O que diferencia o Lineable de um app de notas comum?**
O grafo. Então ele não pode ser uma visualização alternativa. O app abre dentro do grafo, criar e ligar notas acontece nele, e a nota sobe por cima dele sem tirar você do lugar.

**A tela inicial some?**
Some como lista de cartões. O app abre no último espaço usado. Trocar de espaço fica no nome do espaço, no topo. As outras ideias de abertura ficam em Sugestões.

**O que do visual atual fica?**
O metal, mas como material de objetos: aro dos nodes, botão principal. Sai de todo texto. O vidro sai também: superfícies são sólidas e encostam na borda.

## Rodada 2: consequências para o grafo

**Por que o grafo parece mal feito hoje?**
No código, todo node é um círculo de 9 px com contorno de 1,6 px, e o fundo é uma cor lisa. Nada diz o que é cada nota.

**O que um node mostra?**
A imagem do banner dentro de um aro de metal. Sem banner, um disco de grafite com o ícone. Pasta é uma pilha de placas. Sub-espaço é um disco maior com uma miniatura do grafo de dentro. Quanto mais ligações, maior.

**O que entra no fundo?**
Um relevo gerado pelas próprias notas: onde há mais notas ligadas o terreno sobe, e as curvas de nível aparecem. É a assinatura visual do app e muda sozinho quando o grafo muda.

**O que acontece ao tocar?**
O painel sobe com o conteúdo, para nota, pasta e sub-espaço. Sem botão "Abrir". Puxar para cima abre em tela cheia, puxar para baixo fecha.

**E para ligar duas notas no grafo?**
Segurar um node e arrastar até o outro. Segurar e soltar abre o menu.

## Rodada 3: a nota

**Ler e editar são a mesma tela?**
Não. Abre em leitura. Um seletor Ler / Editar fica sempre visível no topo.

**O Markdown aparece interpretado ou não?**
Interpretado por padrão, inclusive na edição: só o bloco tocado mostra os sinais. Um botão na barra de edição troca para o texto puro do arquivo.

**Quantos modos de banner?**
Quatro: fundido (o degradê atual), borda a borda (sem degradê), solto (descolado das bordas) e sem banner. A escolha é por nota, com um padrão em Ajustes.

**E o cabeçalho flutuante?**
Sai. Os controles ficam presos ao topo e ganham fundo sólido quando a página rola.

**Como ficam as conexões?**
Um grafo pequeno em volta da nota, e depois cartões com a imagem de cada uma e o motivo da ligação.

## Rodada 4: organizar

**Para que o banner serve fora da nota?**
Para reconhecer: node, galeria, mosaico, lista, busca, seletor de ligação e a miniatura dentro do texto.

**Quais visualizações?**
Galeria, mosaico, lista e tabela. A tabela existe por causa das propriedades.

**Como reutilizar propriedade?**
"Adicionar propriedade" lista primeiro as que já existem, com tipo e quantidade de uso. Os valores já usados viram opções. Uma tela só para elas permite renomear, trocar tipo e editar opções em todas as notas.

**E em lote?**
Segurar uma nota, ou tocar em Selecionar, troca a barra inferior por ações: propriedade, ligar, mover, Line, lixeira.

## Rodada 5: ícones

**Emoji do sistema?**
Não. Muda de aparelho para aparelho e foge do visual.

**O que oferecer?**
Quatro fontes em um seletor, todas no mesmo tamanho: ícones, emojis próprios, letras e recorte do banner. Sem ícone também é válido.

**Quais bibliotecas?**

| Opção | Licença | Situação |
|---|---|---|
| Phosphor (duotone) | MIT | Escolhida. `phosphoricons_flutter` 1.1.1, atualizado em out/2026 |
| Fluent Emoji Flat, da Microsoft | MIT | Escolhida. SVG empacotado e desenhado com `flutter_svg` |
| Noto Emoji | Apache 2.0 nos SVG | Reserva |
| OpenMoji | CC BY-SA 4.0 | Descartada: obriga a compartilhar derivados na mesma licença |
| Lucide (atual) | ISC | Sai: não tem versão preenchida nem duotone |

No arquivo fica `icon: ph:compass` ou `icon: fluent:steaming-bowl`. Emoji antigo continua sendo lido.

## Rodada 6: consistência

**O que denuncia interface feita por IA, e o que muda aqui?**
Conferido na skill [frontend-design](https://github.com/anthropics/skills) da Anthropic e no catálogo `pixelslop`.

- Rótulo em maiúsculas acima de títulos: proibido.
- Travessão e pontos separando metadados: proibido nos textos do app.
- Texto com degradê: proibido.
- Vidro em tudo: retirado.
- Brilho neon em volta de elementos: retirado.
- Cartão dentro de cartão e grade de cartões iguais: imagem sem moldura e texto embaixo.
- Acessibilidade em destaque: vira uma linha em Ajustes, como nos outros apps.

**Hierarquia de texto?**
Montserrat em tudo. Título 700, seção 700, item 600, corpo 450, apoio 500.

**Barra do Android?**
O protótipo simula a barra de três botões e a de gestos. Tudo que fica embaixo respeita esse espaço. No Flutter: `SafeArea` no que é fixo e `MediaQuery.paddingOf` nas listas.

**Tablet?**
Acima de 720 px o painel vira coluna lateral e o grafo continua ao lado.

## Rodada 7: aba Notas enxuta

**Por que a aba Notas confunde?**
Ela mostra imagem, status, filtros e três botões ao mesmo tempo. A referência passa a ser o Samsung Notes: título, data e começo do texto.

**Para onde vai o resto?**
Imagem, propriedades e ligações aparecem ao expandir uma nota, ou todas de uma vez em "Mostrar imagens e detalhes". O filtro por espaço fica no próprio título. Selecionar e agrupar ficam em um menu só.

**Qual formato?**
Quatro tentativas em Sugestões: Folhas, Linhas, Pastas e Páginas. A recomendada é Folhas, a mais próxima da referência.

**O que representa um espaço?**
Não a miniatura do grafo, que em tamanho pequeno fica igual em todos. Tentativas: Capa, Colagem e Emblema.

**Cantos?**
Painéis com 36 px, botões e campos em formato de pílula.

## Rodada 8: sem navbar e fontes em escala

**O que substitui a navbar?**
Um botão redondo no canto inferior direito, como no Samsung Notes. Ao tocar, sobem cinco bolas com nome ao lado: Criar, Grafo, Notas, Buscar e Ajustes. Criar fica mais perto do polegar. A bola da tela atual aparece preenchida.

**O que se perde?**
Trocar de tela passa de um para dois toques. Em troca, o grafo e a lista ganham a altura da barra.

**Qual é a escala de fontes?**

| Papel | Tamanho | Peso |
|---|---|---|
| Título de tela, em todas | 28 | 700 |
| Seção e título de painel | 20 | 700 |
| Nome de item | 16 | 600 |
| Leitura | 16 | 500 |
| Apoio: data, prévia, botão pequeno | 14 | 500 ou 600 |
| Mínimo: título no grafo, relógio | 12 | 600 |

**Qual aba Notas fica no fluxo?**
Folhas, porque a referência do Samsung Notes foi reforçada. As outras seguem em Sugestões.

## Rodada 9: grids de volta e tentativas em Ajustes

**Por que Folhas saiu do fluxo?**
Copiava o Samsung Notes e jogava fora os banners. O pedido era ser limpo como ele, não igual a ele.

**Como ser limpo e ainda ter grid?**
Só imagem e nome. Status e data aparecem em "Mostrar detalhes".

**O que torna a grid do Lineable própria?**
Ela mostra a rede de notas. No Mosaico, o tamanho vem do número de ligações. Nota sem banner recebe um relevo desenhado a partir das ligações dela. Na Trilha, a Line passa por trás das notas como um cordão. Em Pilhas, cada espaço é uma pilha de banners.

**Como ver as tentativas no celular?**
Ajustes, primeira linha, "Tentativas". A barra do topo só aparece em tela de computador.

## Rodada 10: cartões sob medida, busca e início nas Notas

**O que abre primeiro?**
As Notas, no Mosaico. O grafo fica a dois toques, no botão de opções. Voltar e a tecla de início levam para as Notas.

**Se ninguém escolher nada, o que acontece?**
O layout decide: notas com mais ligações ficam maiores. A descrição aparece quando o cartão tem espaço.

**E quando uma nota impõe o tamanho?**
A grade tem 6 colunas. Larguras: inteira, 2/3, 1/2 e 1/3. Alturas: baixa, média e alta. O imposto nunca muda.

**E se dois tamanhos impostos não couberem lado a lado?**
As automáticas próximas mudam de tamanho para fechar a faixa. Se não houver nenhuma, sobra um vazio, porque respeitar a escolha vale mais que preencher.

**A ordem muda?**
Um pouco. O encaixe pode puxar uma nota de até 16 posições adiante. Sem isso haveria buracos.

**O que cada cartão pode mostrar?**
Título, descrição, última edição e status, cada um com sua chave. A aparência é Banner, Página (texto) ou Só banner.

**Preciso fazer uma por uma?**
Não. Selecionando várias, "Cartão" muda todas juntas. "Voltar ao automático" desfaz.

**Onde isso fica salvo no app?**
No frontmatter do arquivo .md, em `description` e `card`. Assim vai junto com a nota.

**O que havia de errado na busca?**
Era genérica: campo no topo, longe do polegar, e uma lista. Não usava nem os banners nem as ligações.

**Quais tentativas?**
Peneira: todas as notas à vista, e digitar faz crescer o que combina. Mapa: a busca acende o grafo. Frase: monta-se uma frase tocando nas partes. Direta: só o campo e texto. Recomendada: Peneira, por usar os banners e por funcionar sem saber o nome exato.

## Rodada 11: a nota e o motor de Markdown

**O que significa tratar cada marca por conta própria?**
Cada uma tem leitura, escrita e desenho próprios, e nenhuma se perde ao salvar. `-`, `*` e `+` são três marcadores. `---`, `***` e `___` são três divisórias. Tarefas têm cinco estados e destaques têm sete tipos.

**E permitir ou não?**
Ajustes > Markdown lista todas, com uma chave para cada. Desligada, a marca aparece como texto comum e o arquivo não muda.

**Como editar sem ver as marcas?**
O texto é editado já pronto. Digitar `## ` ou `**forte**` formata na hora. `/` numa linha vazia abre os blocos.

**E para ver as marcas?**
Um seletor na barra: `Aa` ou `##`. Nele a nota inteira vira texto, com as marcas coloridas. O app lembra a escolha.

**Onde ficam as opções de cada marca?**
Numa faixa acima da barra, que muda conforme o bloco: estado da tarefa, tipo do destaque, linguagem do código, linhas e colunas da tabela.

**Como o cartão de ligação se diferencia do Jira?**
Pela forma. Redondo é um nó do seu grafo, com o aro na cor do espaço. Quadrado vem de fora, com o ícone do site ou do tipo de arquivo.

**E uma nota que ainda não existe?**
Fica só com contorno. Tocar cria a nota.

**Como mudar um cartão?**
Na edição, tocar nele abre as opções: na linha ou grande, nome, destino, só texto, remover. O cartão grande é `![[nota]]` ou `![[https://...]]`.

**De onde vêm ícone e título dos sites?**
No app, da própria página, guardados no aparelho para funcionar sem internet. No protótipo há ícones prontos para alguns sites, e os outros usam a inicial.

**Há tentativas?**
Três desenhos do cartão: Nó, Etiqueta e Fio. Recomendado: Nó, porque repete o desenho do grafo.

## Rodada 12: revisão de acabamento

Etiqueta é o desenho escolhido para as ligações no texto. A lista de cuidados pedia uma entrevista antes; as respostas saíram do que já estava combinado.

**Qual é o objetivo da tela e a ação principal?**
Ler e escrever uma nota sem distração, e ir de uma nota a outra. Nas Notas, achar e abrir. Na busca, digitar.

**Qual é a stack?**
O app é Flutter. O protótipo é HTML puro, só para decidir. Por isso as regras são números, que valem igual nos dois.

**Qual é o tom e a densidade?**
Sério e enxuto. O banner e o grafo chamam atenção, o resto fica quieto. Sem vidro, sem sombra pesada, sem texto em caixa alta.

**Quais problemas já apareceram?**
Tela poluída, cantos pouco arredondados, fontes sem ordem, cabeçalho colado na borda e barra do celular por cima do conteúdo.

**O que a medição encontrou?**
61 componentes com espaço fora da escala, 9 alvos de toque pequenos, texto 1 px acima do centro em chips e seletores, e palavras compridas cortadas na borda.

**Regras que ficam para o app**
- Espaço: múltiplos de 4. Só 1 e 2 px são livres, para ajuste óptico e linhas. Entre cartões do mosaico, 8.
- Fonte: 28, 20, 16, 14 e 12. Leitura em 16, com linha de 28. O 12 é só para metadado.
- Altura de linha: 32, 24, 28, 20 e 16. Sempre par, para a letra cair no centro.
- Toque: 44 no mínimo. O que é menor à vista ganha área invisível.
- Etiqueta: 24 de altura, ícone de 16, 4 de respiro nos quatro lados do status, canto 8 por fora e 4 por dentro.
- Etiqueta no meio do texto: tocar até 12 px perto dela também abre.
- Nome longo: quebra em títulos, reticências em listas. O status nunca some.
- Vazio: uma frase e um botão que resolve.
- Pressionado: listas clareiam, cartões encolhem um pouco.
- Barras do sistema: 24 no topo e 48 embaixo com botões, 24 com gestos. No Flutter, os valores vêm do aparelho.

## Rodada 13: valores na nota

**O que incomodava?**
Tocar em uma tag abria um painel de tela inteira com uma pilha de opções fora de ordem. Texto com caixa e texto sem caixa começavam em lugares diferentes. E a nota terminava em uma sessão de ligações que ninguém pediu.

**Como um valor é editado?**
Em um popup preso à linha tocada, sem escurecer a nota. Texto e número nem abrem popup: a própria caixa vira campo. Sim ou não troca com um toque.

**Em que ordem aparecem as opções?**
Tags em ordem alfabética, em duas colunas, e a ordem não muda quando se marca uma. Status na ordem em que foi definido, porque ela é a sequência do trabalho.

**E a propriedade em si?**
O nome dela é outro alvo: editar ou tirar desta nota. O valor cuida só do valor.

**Como fica a aparência?**
Todo valor usa a mesma caixa: 28 de altura, canto 8, começo na mesma coluna. Só o status tem cor, igual ao da Etiqueta no texto. Os traços em volta do grupo saíram.

**O que ficou no fim da nota?**
Nada. Ligar continua no menu da nota e no próprio texto, com `[[`. As ligações se veem no grafo.

## Rodada 14: propriedades fora da nota

**Onde ficam as propriedades?**
Fora da nota. Ela abre só com imagem, título, descrição e texto. A lista completa está no menu da nota, em um popup.

**Dá para mostrar?**
Sim, em Ajustes, Propriedades, "Mostrar nas notas": ocultas, no topo ou no fim. Vem oculta.

**E quando aparecem, como são?**
Uma linha corrida de valores, sem a tabela de nome e valor. Status e tags dispensam o nome. Data e número levam o nome dentro da própria caixa. Valor vazio não aparece.

## Rodada 15: investigar a edição

**O que acontecia ao entrar na edição?**
O texto descia: 20 px em Tóquio, até 124 px em uma nota sem banner. A pessoa perdia o ponto que ia corrigir.

**O que acontecia ao tocar em um bloco?**
Surgia uma caixa com 7 px de sobra, quase encostada nos vizinhos. Cada tipo tinha um destaque próprio, cinco ao todo. A tabela mudava de altura em 76 px.

**E os controles?**
Dois seletores iguais na mesma tela, Ler ou Editar e Aa ou ##. Duas faixas embaixo, as duas com ícones cortados. Círculos escuros sobre o banner.

**E no resto do app?**
Raios de canto e ícones em muitos tamanhos sem motivo. Listas de escolha ora em painel, ora em popup. Aviso com cor própria, fora da paleta. Um painel que só servia para abrir um popup.

**Qual é o problema de fundo?**
O app mostrava o modo em vez de mostrar a nota. E cada parte resolvia sozinha como abrir uma escolha.

## Rodada 16: refazer a edição

**Qual é a regra da nota?**
Ler e editar têm a mesma medida. Nada muda de lugar, em nenhum bloco. A exceção é o destaque recolhido, que se abre para ser editado.

**Como se sabe que está editando?**
Pelo cursor, pela barra e pelo sinal de certo no topo. O seletor saiu.

**Onde ficam as opções do bloco?**
Em um popup só, no nome do bloco na barra. A barra cabe inteira em 360.

**Onde foi parar o ##?**
No menu da nota: Editar com as marcas.

**Quais são as três variantes?**
1. Contínua: não há modo. Tocar no texto põe o cursor ali. É a que está no fluxo principal.
2. Margem: o lápis abre a edição e um traço na margem segue o cursor.
3. Foco: o lápis abre a edição, o resto da nota apaga e a barra fica junto do bloco.

## Rodada 17: um padrão para tudo

**Painel ou popup?**
Lista de escolha é popup, preso ao que foi tocado. Painel só para o que pede espaço: imagens, busca de nota, criar, editar uma propriedade.

**Um painel pode abrir popup?**
Nunca, e o código impede. Um passo a mais troca o conteúdo no mesmo lugar, com volta. Popup pode levar a um painel, e aí o popup sai.

**Ícone, palavra ou os dois?**
- Menu de ações: ícone e palavra, sempre.
- Lista de valores: só palavra. A escolhida leva um certo ou um fundo.
- Botão principal, filtro e seletor: só palavra.
- Barra do topo e barra de texto: só ícone, para ações que todos conhecem.
- O nome do bloco na barra é palavra, porque o ícone sozinho não se explica.

**E os avisos?**
Um formato só: a superfície do app, frase curta e Desfazer na cor de destaque. Fica acima do que estiver embaixo. Apagar um bloco também passou a ter Desfazer.

**Quais são as medidas?**
- Raio: 4, 8, 12, 20, 24 e 36. O 36 é do painel.
- Ícone: 16 junto de texto, 20 em menu, 22 na barra.
- Botão principal: cor cheia, sem degradê.
- Lista: sem linha divisória. O espaço separa.

## Rodada 18: fonte e fotos

**O que ainda incomodava?**
Provavelmente duas coisas juntas. A Montserrat é larga: em cartão estreito ela quebra e corta mais títulos que as outras. E os desenhos de exemplo, chapados e saturados, davam cara de amostra ao app.

**Quais fontes entram na comparação?**
Geist, Inter, Figtree, Plus Jakarta Sans, DM Sans, Instrument Sans e Bricolage Grotesque. Todas abertas, então podem ir dentro do app. A Montserrat continua no fluxo principal até a escolha.

**O que muda junto com a fonte?**
Só o peso do texto corrido, para cada uma ficar com a mesma força. Tamanhos e espaços são os mesmos, para a comparação ser justa.

**E as imagens?**
Catorze fotos de natureza do Unsplash. Cada uma conversa com a nota: cerejeira em Tóquio, outono em Quioto, Monte Fuji no trem, trigo no pão. Fotos muito agitadas ficaram fora de cartões com texto.
