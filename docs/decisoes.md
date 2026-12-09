# Registro de decisões

Lista curta do que já foi decidido, da mais nova para a mais antiga.

## 6/dez/2026

- Versão 0.3.1: ao morrer, os itens caem onde o jogador estava; ele renasce só
  com a vida cheia e fica 3 segundos sem levar dano. Itens largados no chão
  entram no salvamento.
- Esqueletos desmoronando de manhã ficam assim por enquanto (aprovado; vai
  mudar depois).
- Versão 0.3.0: primeiros bichos e itens. Detalhes em `docs/fauna.md`.
- As árvores pararam de balançar. Capim, flores e arbustos continuam.
- Porco: vida 25, fome, come capim e flores, procura comida, perde vida de
  fome, foge quando apanha, deixa 2 a 5 linguiças ao morrer.
- Esqueleto: nasce à noite em bandos de 2 a 4, vida 30, golpe 5, persegue o
  jogador a menos de 20 m e caça porcos. Ao nascer o sol ele desmorona.
- Linguiça: primeiro item. Vai para a barra ao encostar, cura 10, some do chão
  em 5 minutos. O botão esquerdo come quando ela está na mão.
- Jogador com vida de verdade (100).
- A mão esquerda mostra o item do espaço escolhido. A roda do mouse também
  troca o espaço.
- Só o desenho de lado tem animação; as outras vistas são paradas e dão um
  pulinho ao andar. As vistas do porco de frente e de costas vieram da arte
  parada; o esqueleto usa a folha dele (que tem frente, lado e costas).
- Modo dev: B faz nascer um porco e N um bando de esqueletos à frente.
- Versão 0.2.1: soco. Botão esquerdo do mouse, só com as mãos vazias (ainda não
  há itens, então por enquanto sempre). Animação de 8 quadros na mão esquerda,
  da folha `arte_bruta/golpes/soco_01.png`.
- O soco pega no 6º quadro, alcança 1,9 m a partir dos olhos, tira 5 de dano e
  gasta 6 de fôlego. Sem fôlego ele sai mais lento e com metade do dano.
  Clicar no fim de um soco já engata o próximo.
- Acertando algo, a câmera dá um tranco e a mão segura um instante. Hoje dá
  para acertar árvores e o chão; seres vão levar golpe quando tiverem corpo de
  colisão, o grupo "atingivel" e a função `receber_golpe`.
- Os golpes ficam numa tabela em `scripts/mundo/golpe.gd`: um golpe novo é uma
  linha nova (quadros, tempos, dano, alcance, fôlego).
- A folha `soco_braceletes_01.png` (punhos de couro com cravos) ficou guardada
  sem uso: o bracelete não combina com a manga roxa de punho dourado.
- Versão 0.2.0: o planeta. O campo fixo saiu; Novo Mundo gera um planeta
  esférico de verdade, com raio de 5.000 m, que dá para rodear a pé.
- Estrutura: cubo inflado em esfera (seis faces), dividido em pedaços de cerca
  de 61 m no nível mais fino, com oito níveis de detalhe. A gravidade aponta
  para o centro e o jogador, a câmera, as plantas e o céu acompanham a curvatura.
- Geração: três ruídos tridimensionais (relevo, temperatura e umidade) saídos
  de uma semente só. A temperatura cai com a latitude e com a altitude. Os
  biomas saem da combinação dos três: oceano, praia, campo, floresta,
  pinheiral, savana, deserto, neve e montanha.
- Uma hora só para o planeta inteiro (não há fuso por região).
- No mar o jogador nada por cima da água, sem afundar.
- Semente: digitada na tela de Novo Mundo; vazio sorteia; texto também serve.
- Salvamento: `user://mundo.json` guarda semente, versão do gerador, posição,
  rumo e hora. O terreno não é salvo. Salva ao sair para o menu e a cada minuto.
  Carregar Mundo passa a funcionar.
- Modo dev: F10 abre o painel do planeta (semente, lugar, pedaços por nível,
  tempo de geração, memória, CPU e GPU, e os quatro mapas) e V liga a pressa
  (25 vezes mais rápido) para cruzar o planeta.
- Detalhes da arquitetura em `docs/planeta.md`.
- Versão 0.1.6: modo dev. Ao clicar em Novo Mundo aparece a escolha "Modo dev:
  sim/não" antes de Começar. As ferramentas de depuração (F1 a F4, [ ], P, T,
  F9) só existem com o modo dev ligado; no jogo aparece o selo "MODO DEV" no
  canto. Sem ele, o relógio do mundo não pode ser mexido.
- Versão 0.1.5: atmosfera dinâmica. Quatro períodos com cara própria: manhã
  (dourada, com neblina ao longe), dia (cores vivas e neutras), entardecer
  (âmbar e terroso, sombras longas) e noite (roxo e azul profundo, lua e
  estrelas). A passagem entre eles é gradual.
- Cada período é um arquivo em `atmosfera/` (manha, dia, entardecer, noite),
  editável no Inspector: cores e força da luz, céu, neblina, tinta, saturação,
  contraste e brilho. Nenhuma textura é duplicada por horário.
- A gradação de cor é uma passada só sobre a imagem do mundo (terreno, sprites,
  céu). As mãos recebem a mesma gradação; o resto do HUD não muda de cor.
- Ferramenta de depuração: F1 manhã, F2 dia, F3 entardecer, F4 noite, [ e ]
  meia hora, P para o relógio, F9 abre o painel com o controle da hora.
- `FonteDeLuz` (luz quente que acende com a noite) está pronta para lanternas,
  tochas e fogueiras, mas ainda não há nenhuma no mundo: falta a arte delas.
- Versão 0.1.4: HUD com as duas mãos (balançam ao andar), barra de vida, barra
  azul, dez espaços de itens (teclas 1 a 0 escolhem) e minimapa redondo com o
  terreno de verdade e a seta do jogador.
- A barra azul mede o fôlego: correr gasta, parar recupera, e quem zera só
  volta a correr depois de recuperar um quarto. Foi escolha do Claude enquanto
  o dono do projeto não decide entre fôlego e mana.
- Ainda nada tira vida do jogador; a barra vermelha fica cheia.
- Versão 0.1.3: ciclo de dia e noite com sol, lua, nuvens e estrelas. O dia
  inteiro dura 15 minutos de verdade; o sol nasce às 6h e se põe às 18h. A luz,
  a cor do céu e a neblina mudam com a hora. Segurar T acelera o tempo.
- Sol, lua e 5 nuvens saem da folha `ceu_dia_01`. As estrelas são desenhadas
  pelo jogo. A folha `ceu_noite_01` fica guardada, ainda sem uso.
- HUD: referência em `docs/referencias/hud_ref.png`. Duas mãos na frente da
  tela, barra de vida vermelha com moldura dourada, barra azul fina embaixo
  dela, barra de 10 espaços numerados (1 a 0) e minimapa redondo no canto de
  cima à direita. Sem retrato nem nível.
- Versão 0.1.2: o botão Atualizar funciona no jogo exportado para Linux. Ele lê
  `publicado/versao.txt` no repositório, baixa `publicado/NewBegins.pck` se o
  número for maior, troca o pacote instalado e reinicia. O pacote anterior fica
  guardado como `NewBegins.pck.antigo`. Pelo editor do Godot o botão avisa
  "Só no jogo instalado".
- As versões são publicadas dentro do próprio repositório, na pasta
  `publicado/`, e não em Releases do GitHub (a sessão do Claude não pode criar
  Releases). Custo aceito: o repositório cresce uns 3 MB por versão.
- Versão 0.1.0: menu inicial montado com as peças do ChatGPT e o primeiro campo
  para andar. Novo Mundo entra no campo, Opções tem tela cheia, Sair fecha;
  Carregar Mundo e Atualizar ficam apagados até existirem.
- O mundo 3D é desenhado em 640x360 e ampliado sem borrar; a interface fica em
  resolução cheia por cima. Motor de desenho: Compatibilidade (o mais leve).
- No campo entram o `carvalho_02`, o pinheiro e a árvore de outono. O
  `carvalho_01` fica guardado, fora do campo.
- Fonte do jogo: Almendra (licença livre OFL), parecida com a da referência.
- Menu inicial: referência em `docs/referencias/menu_ref.png`. Placa de madeira e
  pedra sobre uma paisagem, com os botões Novo Mundo, Carregar Mundo, Opções,
  Atualizar e Sair; o botão selecionado brilha em dourado.
- O repositório fica público e o jogo terá um botão de auto-atualizar, que baixa
  a última versão das Releases do GitHub. Entra depois do primeiro campo andável.
- Texturas de chão recebidas e tratadas: `grama_01` e `terra_01`. As duas
  repetem sem emenda.
- A primeira leva de vegetação chegou e foi tratada: capim, flores, arbusto,
  pinheiro, árvore de outono e dois carvalhos. O `carvalho_02` é a versão mais
  realista; as árvores podem ser trocadas por versões novas.
- Os sprites mantêm as cores originais da arte. A paleta da imagem-guia fica
  como referência para luz, céu e interface.
- A arte bruta é reduzida 8 vezes para virar sprite.
- Repositório: `Generadevde/New_Begins`. Fundação aprovada: estrutura de pastas,
  direção de arte, ferramenta de tratamento.
- Imagem-guia aprovada como referência oficial (`docs/imagem_guia.png`).
- Divisão do trabalho: arte pelo ChatGPT, base e código pelo Claude, direção e
  aprovação pelo dono do projeto.
- Câmera em primeira pessoa.
- Começo simples: um mundo, algumas árvores, o jogador andando. Conteúdo entra
  aos poucos.
- Personagens em forma humanoide, com traços femininos e masculinos bem definidos.
- Método: devagar e orgânico. Nada é criado sem consultar o dono do projeto antes.
- Motor: Godot 4.7 com GDScript.

## Em aberto

- Barra azul: confirmar se é fôlego ou mana.
- Vegetação própria para deserto, praia, neve e montanha (hoje só o chão).
- Mais bichos por bioma.
- Animação de comer na mão (hoje a linguiça some sem animação).
- Animações dos bichos nas vistas de frente e de costas.
- Como criar casas e vilas: editor dentro do jogo para montar casas-modelo com peças (a conversar).
- Soco com a mão direita (hoje só a esquerda soca).
- Umidade influenciada por oceanos, relevo e circulação do clima.
- Arma na mão.
- Arte de lanterna de poste, tocha e fogueira, para as luzes quentes da noite.
- Quantas vistas cada NPC precisa.
- Nome definitivo do jogo.

## Estilo e PixelLab (dez/2026)

- O jogo continua em pixel art. O problema com o ChatGPT era a falta de consistência entre imagens.
- A régua de estilo é `docs/referencias/regua_de_estilo.png` (a cena 6, "HD quente": pixel pequeno e detalhado, cores quentes, sol dourado, contorno seletivo). Toda arte nova segue ela.
- A arte passa a ser gerada no PixelLab: o personagem é criado uma vez, e as direções e animações saem dele. A chave da API fica fora do repositório.
- `ferramentas/tratar_pixellab.py` converte o zip de um personagem do PixelLab para os arquivos do jogo.
- Porco refeito no PixelLab: parado, andar, correr, comer e dano, cada um nas 5 vistas.
- Esqueleto refeito no PixelLab: parado, andar, atacar, dano e morrer, cada um nas 5 vistas.
- Árvores refeitas no PixelLab, com a mesma régua: `carvalho_03` (11 m), `pinheiro_02` (14 m) e `arvore_outono_02` (12 m). As antigas saíram.
- Pendente: arbusto, capim, flores e linguiça ainda são da arte antiga; queda das árvores por código (quando houver machado).

## Inventário (dez/2026)

- TAB abre o painel: 20 espaços de bolsa além dos 10 da barra, e 6 lugares de equipamento (cabeça, tronco, pernas, mãos e dois acessórios: anéis ou brincos).
- Arrastar move (junta pilhas iguais, troca itens diferentes); Shift+arrastar leva metade; soltar fora do painel joga no chão.
- Duplo clique: item de vestir é equipado; o resto pula entre barra e bolsa; o equipado volta para a bolsa.
- Ao morrer cai tudo no chão, inclusive o equipamento.
- Barras: vida mais fina e fôlego mais fino, os dois da largura da barra de itens.
- Arte do painel e dos desenhos de equipamento feita no PixelLab, com o HUD como referência; os espaços são recortados da própria barra de itens.

## As duas mãos (dez/2026)

- Cada mão tem o seu espaço na barra de itens e segura o item dele. Botão esquerdo usa a mão esquerda; botão direito usa a direita.
- Mão vazia dá soco com aquele braço (a direita usa os quadros do soco espelhados). Com comida na mão, come.
- Roda do mouse e teclas 1 a 0 trocam o espaço da mão esquerda; com Ctrl, da direita.
- As duas mãos podem ficar no mesmo espaço. Item de duas mãos (`duas_maos` em Itens) puxa a outra mão junto; quando a mão sai dele, a outra volta para onde estava.
- Na barra: marca dourada com E (esquerda) e azul com D (direita).
- Com item, a mão fecha o punho (arte feita no PixelLab a partir das mãos) e o item passa por dentro dele, desenhado atrás da mão. Cada item diz como é segurado (`na_mao` em Itens: desenho, escala, ângulo e ponto de pega). A linguiça tem um desenho maior só para a mão, no mesmo pixel das mãos.

## Madeira, pedra e criação (dez/2026)

- Itens novos (arte do PixelLab): madeira (tronco) e pedra, pilha de 20.
- Pedras espalhadas pelo chão: mais no campo e na montanha, poucas nos outros biomas. Clique com qualquer mão olhando para uma pedra perto (até 2,6 m) pega, mesmo segurando algo. Pega some de vez.
- A madeira sai das árvores no soco. Árvore tem 100 de vida; com 70 ela tomba (de lado, desenhada de frente para a câmera); deitada, continua levando golpe; com 20 ou menos vai soltando madeira e, quando zera, já soltou de 3 a 8 troncos e some. Árvore derrubada some de vez (é salva).
- A criação fica no mesmo painel do inventário (sem abas), à direita: 3 espaços, seta, resultado e botão Criar.
- Cada espaço aceita pilhas; a ordem não importa. Vale quando os itens são exatamente os da receita, com pelo menos a quantidade pedida; ao criar gasta só o pedido. O resultado aparece antes de criar; sem receita o botão fica apagado e nada acontece.
- Não há lista de receitas no jogo: cada um tem que lembrar (por enquanto).
- Fechar o painel devolve à bolsa o que estiver nos 3 espaços.
- As receitas ficam em `scripts/itens/receitas.gd` e ainda estão vazias: ele vai passando aos poucos, encadeadas.
- Pedra e madeira na mão ficam na frente dos dedos ("frente" em `na_mao`); a linguiça passa por trás.

## Primeiras receitas, resina, armas e bancada (dez/2026)

- "Madeira" passou a se chamar Tora de madeira (o id continua `madeira`).
- Receitas: 1 tora -> 2 madeiras refinadas; 1 madeira refinada -> 4 cabos; 1 cabo + 1 pedra + 1 resina -> faca simples; 4 madeiras refinadas + 3 pedras -> bancada de trabalho primitiva; perto da bancada: 2 cabos + 4 pedras + 4 resinas -> machado de pedra, e 4 cabos + 1 pedra + 2 resinas -> lança.
- Se mais de uma receita servir com os mesmos itens (a faca e o machado usam os mesmos), aparecem setinhas dos lados do resultado para escolher; começa pela que pede mais.
- Resina vegetal: sai dos arbustos no golpe. Arbusto tem 10 de vida e solta de 2 a 4 resinas; some de vez.
- Armas (dano / recarga / alcance a partir dos olhos): faca 8 / 0,8 s / 1,9 m (corpo a corpo, como o soco); machado de pedra 20 / 1,5 s / 2,9 m; lança 15 / 1,2 s / 3,9 m. Na mão, o braço avança e a arma gira no golpe. Valem contra bichos, árvores e arbustos.
- Bancada: segurando o item e clicando no chão (até 4,5 m), ela é construída ali e o item é gasto. Fica salva. A até 3,5 m dela, a criação ganha o 4º espaço (2 por 2) e as receitas de bancada.
- Itens na mão em tamanho de verdade: cada item tem um desenho grande só para a mão (`*_mao.png`, PixelLab), no mesmo pixel das mãos. Os pequenos (pedra, tora, tábuas, resina, bancada) ficam por cima do punho.
- Desmontar ou pegar de volta a bancada: fica para quando fizermos a parte de construção.
- Machado de pedra e lança são de duas mãos, com desenhos maiores. Com as duas mãos no mesmo espaço, a direita segura perto do fim do cabo e a esquerda mais acima; qualquer botão ataca.
- Animações de ataque por arma: machado golpeia em diagonal (de cima à direita para baixo à esquerda), lança e faca furam para a frente (estocada).
- Machado: +30% de dano em árvores (em pé e caídas). Quando houver outras coisas de madeira, entram no bônus.
- A mão fechada tem a manga comprida e inclinada (vindo do canto da tela), para poder subir no golpe sem aparecer o corte.
- Sprites olhando de cima: além de girar para a câmera, inclinam para trás (presos pelo pé) o tanto que a câmera está acima do meio do desenho, para não ficarem finos. Vale para plantas, pedras, bichos, itens no chão, bancada e árvore caída. As árvores em pé não inclinam (são altas).
- Lança: segura deitada, apontando para o meio da tela; a estocada empurra ao longo dela.

## Estilo sombrio low poly (7/dez/2026)

- O jogo sai do pixel art e vai para low poly facetado num clima sombrio, na pegada do Celestia e do Warcraft 3: cores apagadas e frias, fundo escuro, poucos pontos de luz (fungos, resina, olhos) e formas tortas e gastas. Não é terror: incomoda e instiga.
- Os modelos são feitos por código no Blender (`ferramentas/lowpoly/`). Rodar com `python3 flora_sombria.py <pasta>`; os .glb vão para `modelos/`.
- Cada modelo guarda a cor de cada face nos vértices e tem só dois materiais: `corpo` e `brilho` (a força do brilho vai no alfa da cor). No jogo, `Modelo.malha()` troca os materiais pelo `shaders/lowpoly.gdshader`.
- O chão é facetado: cada triângulo tem a sua cor (`Pedaco.PALETA`) e a sua normal. Na fronteira entre materiais cada triângulo sorteia um, e a borda sai em dente.
- As árvores têm uma versão com menos faces para ver de longe (`*_longe.glb`, a partir de 90 m).
- A árvore derrubada cai em 3D, para longe de quem bateu.
- Ciclo do dia mantido, tudo dessaturado: dia pálido e nublado, tarde fria com dourado apagado, noite bem escura.
- Ordem da troca: 1) mundo (luz, chão, plantas, pedras) e vida/fôlego no canto de cima à esquerda (ali vai nascer um quadro com o rosto do personagem, como no Warcraft 3); 2) porco e esqueleto em 3D; 3) braços e itens em 3D (mão normal; vestimentas e terceira pessoa depois); 4) HUD e inventário estilo Minecraft.
- Porco e esqueleto viraram 3D (`modelos/seres/`), em partes com o ponto de giro no lugar da junta. As animações são por código em `scripts/fauna/poses.gd` (andar, atacar, dano, morrer, comer...). O esqueleto morto desmonta no chão; o golpe do esqueleto pega no meio do movimento, como antes.
- O esqueleto segura a espada do jeito certo (lâmina saindo para a frente do punho).
- Braços e itens em 3D (`scripts/mundo/maos.gd`, presos à câmera): mão aberta e relaxada quando vazia, fechada quando segura algo ou soca. Soco vai para o meio da tela; faca fura para a frente; machado desce em diagonal com as duas mãos no cabo; lança vai para a frente ao longo dela. Os itens usam o mesmo modelo na mão, no chão (deitado, girando devagar) e a bancada construída. Mão normal por enquanto; vestimentas e terceira pessoa ficam para depois.
- HUD e inventário refeitos no estilo sombrio, desenhados por código (`scripts/interface/estilo.gd`): vida e fôlego no canto de cima à esquerda, minimapa com moldura de ferro, barra de itens maior (espaços de 54 px). Os ícones dos itens são fotos dos próprios modelos 3D (`ferramentas/lowpoly/icones.py`).
- Inventário no jeito do Minecraft: equipamento e criação em cima, bolsa (10 x 2) no meio e a barra de itens embaixo, no mesmo lugar. Clique pega e larga; arrastar também funciona; botão direito pega metade e larga um por um; Shift+clique ou duplo clique manda direto; clicar fora joga no chão. Criação: 3 espaços em 2 x 2 (o 4º abre perto da bancada); clicar no resultado ou em Criar cria um; Shift+clique no resultado cria o máximo.
- Legibilidade: no low poly, bateu o olho tem que saber o que é. Porco refeito (corpo redondo, focinho rosado grande, orelhas caídas) e arbusto refeito (folhas em leque, gravetos), para não parecerem pedra.
- Esqueleto ao nascer do sol: a ossada desaba e afunda e fica só o crânio (com o capuz) no chão, com metade da vida, sem fazer nada; dá para quebrar o crânio. Quando a noite volta, ele se levanta com a vida cheia.
- Minimapa com o relevo do terreno (sombreado com luz do noroeste e curvas de nível), nas cores do chão do jogo; árvores em pontinhos verde-escuros e bichos ao vivo: os que atacam (`Ser.agressivo`) em vermelho e os mansos em verde.
- A versão do jogo aparece no canto de baixo, à direita.

## Física, bancada, luz e catálogo (7/dez/2026)

- Árvore caída e bancada são sólidas: o jogador e os bichos trombam nelas; o que for baixo (até 0,55 m) dá para subir andando, e pulando dá para subir no tronco e na bancada e andar por cima.
- Inventário e criação no meio da tela; a barra de itens sobe junto ao apertar Tab. No Tab a criação tem só 3 espaços. A criação de 4 espaços (2 x 2, com as receitas de bancada) abre chegando na bancada e clicando nela com o botão direito, mesmo segurando um item.
- Pedras do chão em cinza claro de pedra (antes ficavam da cor do chão).
- Novo lema: de dia um dia bonito (céu azul, chão verde vivo, entardecer dourado), de noite tenebroso (escuro, neblina fechada).
- Luz manda em quem nasce (`Fauna.luz_em`: luz do sol menos a sombra das árvores em volta). Agressivos (esqueletos) nascem no escuro: de noite, ou de dia dentro da mata fechada. Mansos (porcos) nascem onde tem luz. O esqueleto na luz desmonta e vira crânio; no escuro levanta.
- Catálogo de bichos e itens na página do projeto (README) e em `docs/CATALOGO.md`, gerado do próprio código por `ferramentas/catalogo.gd` a cada publicação (`publicar.sh`), então está sempre igual ao jogo.

## Luz de verdade e tocha (7/dez/2026)

- A luz que o jogo "sente" agora é simulada (`scripts/mundo/iluminacao.gd`) com as mesmas coisas que iluminam a tela: o sol só conta se o caminho até ele estiver livre (cada copa de árvore no caminho segura 45% da luz; morro e coisas sólidas tapam tudo), mais a luz do céu aberto acima do ponto, um fiozinho de lua de noite e as fontes de luz por perto (`FonteDeLuz`: forte de perto, fraca de longe, tapada por coisa sólida). Construções sólidas que vierem já vão tapar a luz sozinhas.
- Sombra de tocha pesa: só as 2 fontes de luz mais perto da câmera projetam sombra.
- Tocha (1 cabo + 1 resina → 2 tochas, sem bancada): na mão ilumina em volta; segurando e clicando no chão, fica fincada iluminando (raio de 11 m). Esqueleto não nasce perto e, se chegar na luz dela, desmonta.
- De noite a gradação azulada não apaga mais o laranja do fogo (`luzes_quentes` no shader da atmosfera).
- Próximo grande passo, pedido por ele: cavar, minerar e construir.

## Cavar, minerar e construir (0.6.0, 7/dez/2026)

- Chão em voxel perto do jogador, com cavernas e túneis naturais (`scripts/planeta/subsolo.gd`, ver `docs/planeta.md`). Caverna é escura de verdade: lá embaixo só a tocha ilumina.
- Jogador e bichos agora são corpos físicos de verdade (cápsula, `CharacterBody3D`): caem em buraco, andam em túnel, trombam em árvore caída e construção. Saiu o `obstaculos.gd`.
- Minerar: terra, areia e argila na camada de cima; pedra embaixo; carvão em veios na pedra. Mão vazia cava terra devagar; pá cava terra/areia/argila rápido; picareta quebra pedra e carvão (e cava terra). Pá e picareta são de uma mão (dá para ter a tocha na outra).
- Receitas dele: picareta = 2 cabos + 2 resinas + 4 pedras; pá = 3 cabos + 2 resinas + 2 pedras (as duas na bancada, escolha minha); tocha = 1 carvão + 1 cabo + 1 resina (rende 2, como a antiga).
- Construir em grade (2,5 m): piso, parede, teto e telhado, de madeira e de pedra. A primeira peça cria a grade virada para onde se olha; as próximas encaixam na grade da peça mais perto. Prévia verde/vermelha antes de pôr.
- Receitas das peças (escolha minha, na bancada): madeira — piso 2 madeiras refinadas, parede 3, teto 2 + 1 cabo, telhado 2 + 1 resina; pedra — piso 4 pedras + 1 argila, parede 5 + 2, teto 3 + 1, telhado 3 pedras + 1 argila + 1 madeira refinada.
- Construções (bancada, tocha e peças) desmontam batendo nelas e devolvem o item (pedido antigo dele sobre a bancada).
- Esqueletos também nascem dentro das cavernas, a qualquer hora.

## Chão em blocos de 50 cm e javalis (0.7.0, 7/dez/2026)

- Decisão dele: o terreno e os minérios em **blocos quadrados**, construção com blocos e módulos, personagens e bichos low poly, árvores low poly destrutíveis, vegetação orgânica, água com shader estilizado, iluminação dinâmica, partículas estilizadas (no jeito do Hytale). Blocos de **50 cm** ("dá mais liberdade para construir"); o planeta continua **redondo** (grade enrolada no cubo-esfera; detalhes em `docs/planeta.md`).
- Cavar e pôr blocos um a um, com contorno; subir degrau de 50 cm andando.
- Luz das tochas espalhando de bloco em bloco (todas clareiam, alcance dobrado para 22 m) e caverna escura de verdade.
- Física trocada para a Jolt (a padrão enroscava no chão de blocos longe da origem).
- Pá e picareta de duas mãos (pedido dele); a pá tem golpe próprio (finca a lâmina).
- Cruz de mira cinza-clara no meio da tela; nado mais rápido (3,6 m/s); machado segurado na diagonal, golpe erguendo por cima do ombro e descendo na diagonal; árvore caída sólida com a forma inteira (tronco, galhos e copa).
- Javalis (pedido dele): o porco virou a **fêmea**; **macho** maior com presas (vida 40, 1,3 / 5 m/s, dano 7, revida, territorial: briga até a morte); **leitão** listrado. Namoro com corações quando bem e cheios, leitão em 2-3 dias, adulto em 7 dias (50% macho/fêmea). Bandos de 1 macho + 2-3 fêmeas; a fêmea continua fugindo; sem limite de população. Item novo: presa.
- Escolhas minhas: macho descansa meio dia entre namoros e a fêmea 1 dia depois do parto; cheios recuperam vida devagar (0,1/s); macho desiste de perseguir a 30 m ou 25 s sem acertar (outro macho, nunca); território de 12 m.
- Bichos mansos ficam guardados quando o jogador se afasta e voltam quando ele chega (e vão no salvamento) — pedido dele, para o galpão de porcos.
- Pedido dele para depois: limite de mobs por processamento (colisões simplificadas, navegação compartilhada por grupo, atualização localizada da navegação quando o voxel muda), pensando em hordas atacando construções (ogros, goblins, arqueiros, gigante). O dia, a noite, o sol e a lua são o próximo update.

## Céu de verdade (0.7.1, 7/dez/2026)

- Pedido dele: sol e lua de verdade, nuvens, escurecer sem "cair de repente" (e clarear igual), e neblina ao amanhecer.
- Sol e lua desenhados no próprio céu (`shaders/ceu.gdshader`): o sol é um disco quente com brilho em volta e deixa o horizonte alaranjado do lado dele ao nascer e ao se pôr; a lua é uma bola com manchas e crateras iluminada pelo próprio sol, então as fases saem sozinhas. Ciclo da lua: 8 dias (`Ceu.FASES_DA_LUA`); cheia, ela nasce no pôr do sol. Os dias contados vão no salvamento.
- Cada um tem a sua luz (`LuzDoCeu` e `LuzDaLua`), que acende e apaga devagar com a altura dele. Antes a luz do sol se apagava de uma vez perto do horizonte e o céu caía para o preto em menos de um minuto; agora o escurecer leva umas 4 horas do jogo (2,5 minutos de verdade) e a noite plena começa às 21h (antes 20h). Noite de lua cheia é mais clara que noite de lua nova.
- Nuvens 3D low poly (bolotas facetadas de base achatada) a 260–420 m, até 2 km em volta, iluminadas pelo sol (ou pela lua), tingidas pela hora e sumindo na cor do horizonte ao longe. Saíram as nuvens, o sol e a lua em pixel (`arte/ceu`).
- Neblina do amanhecer: sobe às 4h30, fica forte das 5h45 às 6h45 e some até as 8h30 (neblina do mundo bem mais densa e clara, céu baixo leitoso, o sol aparecendo pálido) e manchas de névoa rasteira no chão em volta do jogador (`scripts/mundo/nevoa_rasteira.gd`).

## Blocos de 1 m e botões (0.7.2, 7/dez/2026)

- Pedido dele: blocos de **1 m** ("50 cm não ficou bom"). O pulo passou a ser de pouco mais de um bloco e, andando contra um degrau de um bloco, o jogador e os bichos pulam sozinhos (auto-pulo, escolha minha no lugar de subir "teleportando").
- Pedido dele: **botão esquerdo ataca e cava sempre** (soco se não tiver arma ou ferramenta, mesmo segurando bloco ou item); **botão direito usa** (pôr bloco, construir, comer, pegar pedra, abrir bancada).
- Pôr e tirar bloco ficou imediato (o pedaço mexido é refeito na hora).
- A iluminação ficava esquisita debaixo de um teto de blocos: o jogo achava que era caverna e apagava o sol do mundo todo. Agora isso só acontece debaixo da terra de verdade (mais de 3 m abaixo do relevo); debaixo de um teto construído a luz do céu gravada nos blocos já escurece o lugar.
- O que foi cavado e posto na grade de 50 cm não vale na de 1 m (o salvamento antigo carrega sem essas mudanças).

## Bovinos, galináceos e noite um pouco mais clara (0.8.0, 7/dez/2026)

- Pedido dele: vaca, boi e bezerro; galinha, galo e pintinho, "seguindo a mesma lógica" dos javalis. Bovinos com o dobro da vida, carne bovina; galináceos com 25% menos vida, carne de frango.
- Galinha (decisões dele): ovo é item que se pega do ninho; precisa namorar com o galo; bota 1 ovo por dia; com 12 ovos fica no ninho de grama e em 2 dias nascem 6 a 12 pintinhos, sem sentir fome nesse tempo; o galo revida e briga como o javali.
- Escolhas minhas: quantidades de carne (vaca 2-5, boi 1-4, bezerro 1; galinha e galo 1-2, pintinho 1); carne bovina cura 14, frango 8, ovo 4; dano do boi e do galo igual ao do javali (7); bandos que nascem sozinhos sorteiam o grupo e o limite subiu de 7 para 12 mansos por perto; se o jogador pega ovos durante o choco, nascem no máximo os que sobraram.
- A noite ficou uns 10% mais clara (pedido dele).

## Modo de construção, lascas e cercas (0.9.0, 8/dez/2026)

- Pilares dele (regra): exploração = liberdade e descoberta; construção = magnitude e criatividade; combate = épico, heroico e lendário.
- Pedido dele: dois modos de construir. Livre, como no Minecraft, com cada botão do mouse sendo uma mão: a mão com o bloco põe, a outra quebra. E o modo construção na tecla B, para obras grandes, arrastando um plano e girando.
- Pedido dele: animação do bloco quebrando com desenho próprio (rachaduras que nascem do meio de cada face e correm tortas para as beiradas, quinas lascando) e as lascas também ao cortar árvore, bater em pedra, construção e planta; tirar o contorno preto do bloco mirado; um balanço leve da câmera ao andar, só para dar entonação.
- Pedido dele: cerca e porteira de madeira. Receitas propostas por mim, para ele conferir: cerca = 1 madeira refinada + 2 cabos → 3 cercas; porteira = 2 madeira refinada + 1 cabo + 1 resina → 1 (as duas na bancada).
- Escolhas minhas: interações (bancada, porteira, ninho, pedra) no botão da mão que não está com bloco; plano do modo B é uma caixa na grade (colunas e camadas) de até 512 blocos, na mesma face do cubo; o que faltar de item fica de fora; o bloco batido "sara" depois de 5 s sem golpe; a cerca tem corpo de 1,5 m (bicho e jogador não pulam); a porteira abre para o lado de longe de quem clica; o nascer de porco de teste passou de B para J.
- 0.9.1 (pedido dele): quebrar contínuo segurando o botão. Escolha minha: segurar só repete golpe (quebrar e atacar); pôr bloco, comer e mexer em bancada/porteira continuam sendo um por clique.

## Fúria, nível e árvore de habilidades (0.10.0, 8/dez/2026)

- Pedido dele: fazer o básico dos 3 pilares e depois aprofundar. Agora o combate: barra dourada comprida em cima (fúria) que enche batendo, levando golpe e no meio do confronto, e baixa devagar quando para (vai ter serventia depois); nível perto da vida com uma barrinha fina; árvore de habilidades no T, em forma de árvore, com losangos, só a base e uma à frente (+10% de dano no soco).
- Decisões dele: experiência por matar bichos e monstros (outros jeitos depois); sem defesa por enquanto; 1 ponto por nível, a habilidade custa 1; nível 2 com uns 5 bichos.
- Escolhas minhas: experiência = vida máxima do bicho; nível n pede 120 × 1,35^(n−1); fúria +8 por golpe acertado, +6 por golpe levado, +1,5/s durante a briga (até 4 s depois do último golpe), −4/s fora dela; o acelerar do tempo de teste passou de T para Y.
- Pedidos dele: esqueletos (e todos os bichos) não pulavam o degrau — o pulo era cancelado no quadro seguinte, corrigido; com bloco ou qualquer item na mão, mirando num bicho, a mão bate (soco); travada ao quebrar bloco — o pedaço agora é refeito fora da linha principal, na frente da fila; tela de carregamento que só sai com o chão de cima e o fundo (cavernas) prontos (ou depois de 2 minutos).

## Investida fatal, atalhos Q/R e criação ligando materiais (0.11.0, 8/dez/2026)

- Números dele: fúria +4 ao acertar, +2 ao levar golpe, +0,5/s na briga, −2/s fora dela (devagar, épica); cada nível pede 15% a mais (vão ser muitos níveis).
- Pedido dele: Investida fatal, ativa, na frente do Punho firme: avança uns 4,5 m, o primeiro bicho que bater leva o dobro do dano da mão e é empurrado 2 a 3 blocos; recarga de 45 s. Q e R usam as ativas; dois losangos à esquerda da barra; na árvore ficam os dois atalhos e a habilidade vai para eles arrastando. Árvore com arrastar (mover) e rodinha (zoom).
- Pedido dele: a criação nova, do jeito planejado, para ele ver e aprovar: C abre a de mão (roda, só o simples); clicar na bancada abre a mesa (tudo). A antiga, de espaços, fica no TAB até ele aprovar.
- Escolhas minhas: Investida custa 1 ponto; o dano da mão é a arma da mão esquerda (senão a direita, senão o soco com Punho firme); avanço de 0,22 s com a câmera abrindo; no modo construção o R continua girando o plano; clicar num atalho na árvore esvazia ele; na criação, a quantidade sai sozinha da receita (ligar só escolhe os materiais) e, quando mais de uma receita usa os mesmos materiais, as setinhas < > trocam.
- 0.11.1 (decisão dele, para quando tiver muitos itens): escolhido o primeiro material, só os que combinam com ele ficam à mão (chegam perto e brilham; os outros apagam e se afastam); a roda de mão tem abas por tipo (Todos, Madeira, Pedra e minério, Planta, Bicho, Feitos) e anéis de 12; a mesa da bancada agrupa os materiais por tipo nos cantos, anda arrastando e tem zoom na rodinha.
- 0.11.2 (decisão dele): receitas com os mesmos materiais se diferenciam pela quantidade, que o jogador põe — cada clique num material escolhido soma uma unidade (losanguinhos dourados; vermelhos se passar do que tem), botão direito nele tira uma, fora deles desfaz tudo. A receita só fecha com as quantidades exatas; acabaram as setinhas. No futuro: um livro guia com as receitas (ideia dele).

## Nascimento e processamento dos bichos (0.12.0, 8/dez/2026)

- Decisões dele: agora só o motor por processamento (a horda vem depois, em cima dele); limite pelo desempenho, sem teto ("se o PC aguenta 100 ou 500, que tenha"); mansos longe ficam guardados e agressivos somem, como antes.
- Escolhas minhas: três níveis de detalhe (perto 45 m com física, meio 90 m a 5 passos/s sem física, longe 140 m a 1,7 passo/s); orçamento de 2 ms por quadro para os de longe; lotação começa em 48, sobe 4 a cada 2 s quando folgado (57+ quadros e física < 6 ms) e cai 15% quando pesa (< 50 quadros ou física > 10 ms), mínimo 16; 40% da lotação para mansos; empurrão só entre os de perto, numa grade de 2 m. O bicho longe respeita cerca, parede e bloco (para o curral não fugir quando o jogador se afasta).
- Teste no servidor: 300 bichos juntos ficaram em 20 perto, ~180 no meio e ~100 longe, com a física em 4 ms.

## Fogueira, fornalha, muro, porta, espinhos, faca de presa e aranha (0.13.0, 8/dez/2026)

- Pedido dele: fogueira (madeira + cabo + resina, ou madeira + carvão) acesa por uma noite e um dia e depois desmancha; clicando nela abre uma telinha com até 4 itens assando, cada um com seu tempo (carne bovina 1 minuto); assados curam 75% a mais. Muro de pedra (2 pedras), parede de pedra (4 pedras), porta de madeira (6 madeiras refinadas), fornalha de pedra (queima madeira, resina e carvão; assa 25% mais rápido; minérios depois), espinhos (6 toras; 10 de dano em quem cai em cima; aguenta 3 quedas), faca de presa (2 presas, 4 resinas, 2 pedras; o dobro do dano da faca de pedra). Aranha gigante (do tamanho de uma vaca; escuro; casulo de teia de dia; joga teia que pode errar e prende 7 s, recarga 25 s; mordida; vida 75, dano 12; deixa 0 a 4 teias). Regra: agressivos atacam os passivos; os machos podem reagir.
- Decisões dele: muro = cerca de pedra (liga com os vizinhos), parede = a de 2,5 m; porta na grade das paredes; agressivos vão no mais perto (bicho ou jogador); preso na teia não anda mas olha e bate.
- Escolhas minhas: tempos de assar (carne bovina 60 s, frango 45 s, linguiça 40 s, ovo 25 s; na fornalha 25% menos); assados novos (carne bovina assada, frango assado, linguiça assada, ovo cozido); um dia = 15 min de verdade; combustível da fornalha (madeira 60 s, resina 30 s, carvão 120 s; só queima com algo cru dentro); fornalha = 8 pedras + 2 argilas (bancada); fogueira é de mão, o resto na bancada; espinhos dão 1 por receita; a aranha nasce em 30% das vezes no lugar do bando de esqueletos; a teia voa a 15 m/s para onde o alvo estava (com um pouco de espalhamento).
- 0.13.1 (pedido dele): a fornalha acesa clareia em volta; o fogo da tocha (na mão, no chão e fincada), da fogueira e da fornalha dança (as chamas balançam, esticam e piscam, cada língua no seu ritmo, no shader lowpoly) e solta faíscas que sobem e esfriam (tocha fincada, fogueira, fornalha pela chaminé e pela boca).
- 0.13.2 (ele: "a tocha na mão não tá legal"): achei que nenhuma face de brilho acendia — o exportador do Blender junta os materiais "corpo" e "brilho" num só —, então agora quem brilha é decidido pelo alfa da cor do vértice (as faces de brilho têm alfa < 1). Com isso acendem as chamas da tocha, da fogueira e da fornalha, as brasas, e os olhos da aranha e do esqueleto. Os braços e o que eles seguram ficam numa camada de desenho própria: a luz da tocha na mão não pega neles (deixava a mão branca) e uma luz fraca só deles faz esse papel. A tocha na mão fica mais inclinada.

## Exploração, parte 1: relevo novo, lagos, represas e rios (0.14.0, 8/dez/2026)

- Pedido dele (pilar da exploração: liberdade e descoberta): rios, lagos e represas; montanhas e morros; florestas cheias; praias e oceano; o mundo cheio de lugares bonitos (cachoeiras e cânions, clareiras e campos floridos, formações de pedra, ilhas e baías, lugar para ver o pôr do sol, uma planície com vários rios correndo). "Pode fazer tudo até finalizar."
- Decisões dele: a água em blocos que escorre, mas finita (não infinita como no Minecraft), com força: uma camada de blocos segura tanta água; muita água é perigoso romper. A água desenhada em low poly, não em cubo. Represa = lago natural barrado. Mundo novo (relevo trocado). Na nascente a água é mais azul escura. Bordas dos blocos mais suaves (sem o risco escuro).
- Como a cachoeira existe com água finita: as nascentes soltam uma vazão fixa para sempre (a única coisa que cria água); o rio desce até o mar, que engole. Volume parado é finito; o rio tem vazão.
- Feito agora: gerador versão 2 (costa recortada, ilhas perto da costa, praias largas, morros redondos, serras de até ~640 m em degraus de paredão de 14 m, chapadas com paredão, pilares de pedra em algumas regiões); lagos (9% das células de 700 m; beira torta) e represas (lago segurado por um paredão quando o chão de fora é bem mais baixo); rios traçados das nascentes (7 por região de 4 km, acima de 75 m) descendo pelo lado mais baixo, cavando cânion onde não há descida, atravessando lagos (saem pela beira mais baixa); a superfície da água só desce e onde cai mais de 3 m é cachoeira (cortina de espuma); planícies baixas cortadas por riachos; água low poly facetada com ondinhas perto do jogador (inclusive o mar) e de longe nos pedaços do planeta; nadar em qualquer água; bichos não entram na água; plantas não nascem dentro da água. Salvamento antigo: fica o inventário, o nível, a vida e a hora; o resto (lugar, construções, bichos, blocos mexidos) começa no mundo novo.

## Exploração, parte 2: água viva finita (0.15.0, 8/dez/2026)

- Perto do jogador (12 m em volta de onde um bloco foi mexido) a água vira "viva": cada célula de 1 m guarda uma quantidade de água, que desce primeiro e depois escorre pros lados, sem criar nem sumir água. Longe disso a água fica "dormindo" no nível natural.
- De onde vem: o mar não acaba (engole e dá); o rio dá uma vazão fixa; o lago dá água mas o nível dele baixa. Água funda (mais de 7 m) fica parada e serve de chão para a de cima.
- Força: cada bloco que segura água de lado aguenta uma altura de água, somando até 6 camadas atrás dele (terra 1,2; areia 0,6; argila 2; pedra e carvão 5; cada ponto = 1,5 m de água). Passou, estoura e a água sai de uma vez. Onde a água corre forte (enxurrada) ela empurra e machuca.
- Pôr bloco onde tem água empurra a água para cima. A água viva é desenhada no mesmo low poly, com cortina de espuma onde cai.
- Escolhas minhas: os números de força acima, o raio de 12 m, a vazão do rio (0,6 por passo) e o tamanho da enxurrada que machuca.

## Exploração, parte 3: mata fechada, clareiras, campos floridos e lugares especiais (0.16.0, 8/dez/2026)

- Floresta e pinheiral bem mais cheios: mais pontos por pedaço, troncos a 3,2 m uns dos outros (fora da mata, 5 m), samambaias no chão, cogumelos (alguns brilham fraco), troncos caídos com musgo. Dentro da mata fica escuro pela sombra das copas.
- Clareiras pequenas no meio da mata (só capim, flores e cogumelo) e campos floridos no campo, com flores novas de cores quentes (amarelo, laranja, branco, rosa).
- Lugares especiais, um a cada ~520 m em parte das células: árvore anciã (30 m, raízes enormes, fungos que acendem) no meio de uma clareira de 26 m; arco de pedra natural (montanha, savana, deserto e às vezes no campo); mirante (laje de pedra no topo de morro ou na beira de chapada, onde a vista desce para pelo menos dois lados — para ver o pôr do sol). Eles têm corpo de verdade: dá para subir no arco e na árvore anciã. Não se derrubam.
- Salvamento: a vegetação mudou de lugar, então o que foi tirado antes (árvores cortadas, pedras pegas) é esquecido; construções e o resto ficam.
- Escolhas minhas: a árvore anciã não se corta (é um marco do mundo); as quantidades de cada planta; o tamanho da clareira; as cores das flores novas; onde cada lugar especial aparece. Recifes ficaram para depois.

## Combate: perigo por região, noite vermelha e hordas (Cb 0.17.0, 8/dez/2026)

- Regra dele: toda atualização é de um pilar e a versão leva a inicial na frente: Ex (exploração), Co (construção), Cb (combate). Fica em `application/config/pilar` no project.godot; o número continua igual para o atualizador.
- Região = o pedaço de 64 m onde o jogador está mais os 8 em volta (192 m). Cada noite que acaba (às 6h) soma +1 de perigo nos 9 pedaços. O perigo do lugar é o nível dos bichos que nascem ali (cada nível: +10% de vida e de dano, um pouco maiores; a experiência acompanha a vida) e deixa os bandos maiores e mais frequentes.
- A cada 10 noites, a noite vermelha: lua cheia vermelha, céu e neblina puxando para o vermelho, sem vento (as plantas param, as nuvens param). Hordas em ondas (a cada 22–32 s) chegam de um lado, de 38–55 m, e caçam o jogador mesmo na luz. Quebram construções e blocos que estiverem no caminho. Cada noite vermelha vem 3 níveis acima da anterior, e a região ganha +3 de perigo além do +1 normal. Ao amanhecer a horda vai embora.
- Na tela, embaixo do minimapa: o dia, o perigo do lugar e quantas noites faltam para a vermelha.
- Escolhas minhas: +10% por nível; bloco de terra aguenta ~5 golpes e pedra ~13 (no nível 3); a horda não nasce durante a tela de carregamento.

### Correções dele (Cb 0.17.1)

- Ondas espalhadas pela noite (19h às 4h30): 3 na primeira noite vermelha, e cada noite vermelha depois tem 1 ou 2 ondas a mais. Cada onda tem 4 a 11 bichos, todos da mesma espécie (20% das ondas são de aranhas — escolha minha).
- O nível não deixa o bicho maior: bicho grande vai ser chefe.
- O que a horda quebra (bloco ou construção) cai no chão como item, igual quando o jogador quebra.
- No amanhecer, de 10% a 30% da horda fica por ali como bicho comum (esqueleto no sol desmonta em crânio e levanta de novo à noite).

## Anotado para a próxima versão de combate (pedido dele)

- Chefes (versões grandes dos bichos) e variantes.
- Bichos segurando equipamento.
- Também nesta versão (escolhas minhas): bicho não bate mais através de parede (precisa ver o alvo direto); bicho da horda preso no terreno longe da base (mais de 18 m) não fica cavando o morro — depois de 4 s ele dá a volta e reaparece mais perto, do mesmo lado. Perto da base ele quebra o que estiver no caminho.

## Clima, parte 1: chuva, neve, vento e raios (Ex 0.18.0, 8/dez/2026)

Pedido dele: chuva, tempestades, vento e fenômenos; clima por lugar; raio machuca e põe fogo; chuva apaga fogueira e tocha; vento forte empurra; chuva enche lagos e rios; neve no frio, acumulando; "faça bonito o visual de tudo, o vento forte tem que ser perceptível".

- O tempo é um campo de manchas (frentes de ~1,5 km) que andam pelo planeta (~380 m por hora do jogo). Lugar úmido chove mais, deserto quase nunca; há épocas mais secas e mais chuvosas. Dá para ver a chuva chegando: nuvens escuras e cortinas de chuva embaixo delas, lá longe.
- Perto: pingos inclinados pelo vento, flocos de neve que rodopiam (onde é frio), folhas e poeira voando no vento forte. Céu fecha cinza, neblina fecha, o sol some; na tempestade fica escuro. Chão e plantas ficam molhados (mais escuros); a neve cobre o que olha para cima nos lugares frios e derrete no calor. A água fica agitada e turva; rios e lagos sobem um pouco.
- Vento: brisa balança; vento forte deita árvores, capim e mato para o lado do vento em rajadas que correm como ondas. As árvores agora balançam também. Na ventania o jogador é empurrado e os itens no chão são arrastados (só no tempo, não debaixo de teto).
- Raios na tempestade: o céu clareia, o risco pisca, a árvore alta perto chama o raio e pega fogo (o fogo sobe por ela e no fim ela tomba); quem está a 4 m se machuca (mais no alto e sem teto).
- Chuva no fogo: a tocha fincada no tempo apaga (ponta preta); acende de novo com o botão de usar. A fogueira no tempo gasta até 12 vezes mais rápido e apaga de vez. A tocha na mão apaga na chuva e volta a acender debaixo de teto. A fornalha não apaga.
- Água viva: a chuva enche a água que está ao céu, devolve o nível dos lagos baixados e o rio vem com mais água.
- Escolhas minhas: tamanho e velocidade das frentes; neve abaixo da temperatura 0,33; raio a cada 3–14 s na tempestade, a 30–170 m; dano do raio 15–45; tocha apaga com ~4 s de chuva; a tocha na mão volta sozinha debaixo de teto; a fogueira não volta.

## Clima, parte 2: fenômenos (Ex 0.19.0, 8/dez/2026)

- Arco-íris: depois de chuva forte, quando ela para e o sol aparece (nem alto nem baixo demais), do lado oposto ao sol; com o segundo arco, mais fraco. Some em umas horas.
- Neblina de manhã nos vales: a neblina rasteira do amanhecer junta mais grossa onde é mais baixo que o jogador e vem mais forte depois de chuva.
- Estrelas cadentes: de noite, céu limpo, de vez em quando uma risca o céu.
- Furacão (tornado): nasce raro na tempestade forte (8% por hora de jogo), longe, e anda pelo mundo uns minutos. Funil de nuvem girando e serpenteando, poeira no pé, detritos voando. Até ~14 m: árvores tombam, construções arrebentam, bichos se machucam; até ~32 m: o jogador é puxado, gira e é jogado para o alto (e se machuca perto do centro). O vento dele se sente a 220 m. Itens no chão voam.
- Tsunami: raro (2,5% por dia) e só com mar a menos de 600 m: a terra treme (a tela balança), depois vem do mar uma muralha de água de ~11 m com crista de espuma; ela entra na terra até ~10 m de altura e perde força. Na frente dela: o jogador é arrastado e se machuca, construções baixas arrebentam, itens são levados.
- Mudas: ao cortar árvore, às vezes sai uma muda. Planta-se na terra (grama ou terra). Ela cresce com água — chuva em cima ou rio/lago a 3 m — e em uns 3 dias vira árvore (que dá 3–5 madeiras e às vezes muda). Sem água por um dia e meio, seca.
- Modo dev (F9): botões de tempo — Natural, Chuva, Tempestade, Neve, Furacão, Tsunami, Arco-íris.
- Escolhas minhas: as chances do furacão e do tsunami, os tamanhos, os danos, os 3 dias da muda e o dia e meio para secar; a muda vira um carvalho.

## Sons e músicas (Ex 0.20.0, 9/dez/2026)

Pedido dele: natureza e clima, ações do jogador, bichos, interface e fogo; músicas que tocam de vez em quando, com variedade, e música de combate; "faz bem feito". Tudo criado do zero por código (ferramentas/sons: sintese.py, efeitos.py, musica.py → sons/efeitos e sons/musica, em .ogg).

- Efeitos (79 sons, 190 arquivos com as variações): ambiente em laço (vento, ventania, chuva, chuva no teto, mar, rio, cachoeira, grilos, caverna, fogo, furacão, tremor); pássaros (6 cantos), coruja, trovão perto e longe, estalo do raio, folhas; passos por chão (grama, terra, pedra, areia, madeira, neve, água), pulo, pouso, bater/quebrar/colocar por material, machado, golpe no ar, acerto em carne e em osso, dor, comer, pegar item, criar item, subir de nível, investida, fúria cheia, morte, respingo, nadar, árvore caindo, acender fogo, tocha apagando, porta; esqueleto, aranha, porco/leitão, javali, vaca/boi/bezerro, galinha, galo (canta ao amanhecer), pintinho; corneta da horda, sino da noite vermelha; cliques e painéis da interface.
- No jogo (autoload Sons): sons 3D (vêm do lado certo e somem com a distância), variações com um pouco de tom diferente, camadas de ambiente pelo lugar (perto do mar, do rio, da cachoeira, na mata, no alto, na caverna, debaixo de teto), tudo abafado debaixo d'água, o trovão chega depois do clarão (pela distância).
- Músicas (9): amanhecer, campos, mata profunda, noite estrelada, neve, horizonte, caverna (calmas, 2,5–3,5 min); combate e noite vermelha (em laço). As calmas tocam de vez em quando (2,5 a 6 min de silêncio entre elas), escolhidas pelo momento (manhã, mata, noite, neve, caverna, alto), sem repetir as duas últimas. Na luta entra a de combate (sai 14 s depois do último golpe); na noite vermelha, a dela. No menu toca "horizonte".
- Opções: volume de Música, Efeitos, Ambiente e Interface (fica salvo).
- Escolhas minhas: os instrumentos e o clima de cada faixa, os tempos de silêncio, quais sons cada bicho faz, os volumes de cada coisa.

## Combate: chefes, variantes, armas nos bichos e habilidades novas (Cb 0.21.0, 9/dez/2026)

Regras dele:
- Chefe: todo bicho agressivo pode nascer chefe. Chance de 1% + 0,25% por nível de perigo da região. 2 a 3 vezes maior e 2 a 5 vezes a vida (por cima do nível, que já aumenta).
- Variante: qualquer bicho (chefe também), 5%. Um atributo (velocidade, força, vida ou resistência) multiplicado por um sorteio igual de 0,5 a 10. Cor diferente. Elementais ficam para depois.
- Armas: categoria que qualquer bicho pode ter; por agora só o esqueleto: faca, machado, pá ou espada. Ao morrer, chance de 0 a 25% de soltar a arma.
- Habilidades: galho novo de velocidade ao lado da força (Passo ligeiro +5%, Passo veloz +10%, Pés de vento +15%, somando até 30%); Golpe pesado (+5% de dano, passiva), filho do Punho firme, do lado da Investida.

Escolhas minhas:
- Cor da variante pelo atributo: amarelo velocidade, vermelho força, verde vida, azul resistência. Resistência divide o dano que o bicho leva.
- Esqueleto nasce armado 35% das vezes; a chance de soltar a arma (0 a 25%) é sorteada quando ele nasce. A arma soma metade do dano dela no golpe do esqueleto. O esqueleto sem arma bate com a mão (o modelo não tem mais a espada fixa).
- Espada enferrujada virou item (dano 14), só cai do esqueleto.
- O chefe dá mais experiência porque a experiência segue a vida.
- O +5% de dano vale para o dano em bichos e monstros.
- Bichos mansos guardados (que somem de perto) voltam com o nível, a variante e a arma.

### Correções dele (Cb 0.21.1)

- Sem barra de vida de chefe: isso é só uma variação do bicho; barra fica para os chefes de verdade, que virão depois.
- O chefe também tem dano multiplicado, sorteado à parte (2 a 5×, escolha minha de faixa, igual à da vida).
- Números de dano: sobem e somem onde o golpe pegou. Amarelo-claro quando o jogador bate, vermelho quando o jogador leva (aparece na frente dos olhos), cinza quando outro bate (bicho em bicho, raio, furacão). Número maior para dano maior.

## Arco, ferro, durabilidade e couro (Cb 0.22.0, 9/dez/2026)

Regras dele:
- Arco: 2 toras + 4 linhas. Flecha de madeira: 1 tora = 3 flechas, dano 2, alcance médio. Linha: 2 teias = 1 linha.
- Arco: segurar o botão puxa a corda, soltar atira. Barrinha de 0 a 100; soltando entre 70 e 80 o dano vai a 1,5×. Dano = (arco de madeira 6 + flecha 2) × a puxada.
- Esqueletos podem vir com arco.
- Ferro: minério em grandes veios (4 a 60 blocos) no fundo do chão e nas cavernas; derrete só na fornalha (a fogueira é só para comida) e vira lingote. Cabo de ferro = 6 lingotes; chapa de ferro = 14 lingotes.
- Bancada de pedra: faz as coisas de ferro. Ferramentas de ferro: a mesma receita das de pedra, com chapa no lugar da pedra; podem ter cabo de madeira ou de ferro. Espada de ferro: 1 cabo (de madeira ou de ferro) + 3 chapas.
- Durabilidade em ferramentas e armas, somando as partes: madeira 28, pedra 60, ferro 156.
- Vacas e bois deixam 2 a 6 couros. Armadura de couro: capuz (6 couros, +5 de vida, 2%), colete (16, +15, 4%), calças (10, +10, 3%), sapatos (4, +2, 3%).
- Esqueletos podem vir de armadura (35%: quase sempre uma peça, às vezes mais ou completa); 10% de chance de deixar couro.

Escolhas minhas:
- Durabilidade: pedra = cabo 28 + cabeça 60 = 88; ferro com cabo de madeira 184; ferro com cabo de ferro 312; arco 56 (duas partes de madeira); faca de presa 88; espada enferrujada 120. Cada golpe que pega gasta 1; cada flecha atirada gasta 1 do arco. Barrinha no espaço (verde → amarelo → vermelho); em 0 quebra com som. A armadura não gasta (por enquanto).
- Ferramentas de ferro (dano / recarga): faca 12 / 0,75 s; machado 30 / 1,4 s (+50% em madeira); lança 22 / 1,1 s; pá 9 / 0,55 s; picareta 17 / 0,75 s e cava pedra inteira de uma vez; espada 22 / 0,9 s. Cabo de ferro só muda a durabilidade.
- A corda enche em 1 s e fica cheia; o tiro sai mais rápido quanto mais puxado (até 34 m/s), a flecha cai com a gravidade (um pouco mais fraca que a do corpo). Metade das flechas que fincam fica no chão para pegar de volta. Sem flecha na bolsa o arco não puxa.
- Bancada de pedra = 12 pedras + 4 madeiras refinadas + 2 argilas, na bancada de madeira. Ela também faz tudo da de madeira.
- Arco, armaduras e a bancada de pedra saem na bancada; linha e flechas, na mão. A tora sozinha dá madeira refinada ou flechas: na criação apareceram setinhas para escolher quando os mesmos materiais dão duas coisas.
- Minério: veios de ferro a partir de 5 m de fundo, cerca de 1% da pedra funda (medido: veios de mediana 8 blocos, quase todos entre 4 e 60). Bloco cor de ferrugem; a picareta de pedra já quebra.
- Equipamento ganhou o lugar dos pés.
- Esqueleto de arco fica entre 7 e 12 m, recua se o jogador chega perto, atira a cada 2,2 s (dano 6, mais nível e força) e erra um pouco; as flechas dele só acertam o jogador. Peças de couro aparecem no corpo do esqueleto. A vida e a resistência da armadura valem para ele também.
- O couro do esqueleto de armadura: 1 a 2.

## Consertos e livro de receitas (Co 0.23.0, 9/dez/2026)

Pedidos dele:
- Cavando para baixo parecia não ter pedra e o jogador caía no vazio. Era o desenho: num buraco fundo, as paredes do buraco não eram desenhadas (as colunas do lado eram tratadas como "tudo maciço por dentro"). Agora as colunas vizinhas de um bloco cavado entram no desenho inteiro e as paredes aparecem. Também não se cava mais abaixo do fundo do mundo de blocos (36 m), onde se caía para fora.
- Tecla E: pega o item no chão, a pedra solta ou o ovo do ninho que estiver na mira (mira folgada, até 3,6 m dos olhos). Embaixo da mira aparece "E pegar ...". O clique continua funcionando como antes.
- Noite: depois da meia-noite (quando a lua já se pôs ou é lua nova) ficava preto. Agora, sem lua, fica uma luz fraca de estrelas vinda do alto, quase tão forte quanto a lua.
- Visão dos bichos dobrada: esqueleto 40 m, aranha 48 m; o javali e o boi bravos desistem só a 60 m.
- Bicho invisível que empurrava: era um bicho numa caverna embaixo (ou em cima) do jogador. O empurrão, o golpe e a distância dos bichos não olhavam a altura. Agora só esbarra e só se acerta quem está na mesma altura, e a distância dos bichos conta a diferença de altura.
- Livro de receitas: o livrinho no canto de cima da criação (C ou bancada) abre um livro aberto, com capa de couro e páginas de pergaminho. Abas (fitas) por categoria: Ferramentas e armas, Armaduras, Ferro, Construção, Materiais e Fogo (o que assa e derrete). Cada receita mostra os ícones com a quantidade, a seta, o resultado, o nome e onde se faz. Vira página nas setas do canto, na rodinha ou nas setas do teclado (cima e baixo trocam de aba); passando o mouse num ícone aparece o nome. Esc, C ou botão direito fecham.

Escolhas minhas:
- Versão de Construção (Co), por causa do livro.
- Categorias do livro e o que vai em cada uma; 6 receitas por página.
- O alcance do E e a força da luz das estrelas.

## Inventário novo, pausa, vários mundos e bloco só no B (Co 0.24.0, 9/dez/2026)

Pedidos dele:
- Livro de receitas maior, com ícones maiores.
- A criação antiga (os espaços no TAB) saiu; a criação é só a da tecla C e da bancada.
- Inventário reorganizado: o equipamento como um boneco (cabeça, tronco, pernas e pés no meio; mãos de um lado, acessórios do outro) e, ao lado, a ficha (vida, resistência, nível, bônus das habilidades e o que cada peça vestida dá). Passando o mouse num item aparece o nome (e a durabilidade).
- Esc abre a pausa (o jogo para): Continuar, Salvar, Carregar, Opções (tela cheia e volumes) e Sair para o menu (salva antes).
- Vários mundos salvos: cada mundo tem nome e um arquivo. No menu, Novo Mundo pede o nome (e a semente); Carregar Mundo lista os mundos. Na pausa, Carregar lista todos e o x do lado apaga (clicando duas vezes). O mundo salvo das versões antigas virou o "Mundo 1".
- Bloco na mão: fora do modo construção (B) os cliques sempre quebram; o bloco só se põe no modo B (escolha dele entre as opções que dei).
- Estilo do jogo: ele ainda está decidindo. Fiz 3 telas de exemplo da página inicial (sombrio entalhado, pergaminho, limpo moderno) para ele escolher; a página inicial do jogo continua a mesma até lá.

Escolhas minhas:
- O jogo para (pausa de verdade) com o Esc aberto; a música continua.
- Na pausa aparecem até 7 mundos; no menu, os 5 jogados por último.
- As dicas da tela de carregamento falam do E, do Esc e do modo B.

## Luz bonita e o clima do ciclo das hordas (Ex 0.25.0, 9/dez/2026)

Pedido dele: nada pixelado; manhã com iluminação muito boa, o sol irradiando; algumas manhãs com neblina; a tarde mais avermelhada. E a referência que ele gostou (feita no ChatGPT): a atmosfera muda com o ciclo das hordas — dias 1 a 6 mundo vivo, bonito e acolhedor; dias 7 a 9 névoa crescente, céu fechado e tensão; dia 10 lua vermelha, partículas no ar e caos; dia 11 amanhecer dourado e sensação de vitória.

- Sem pixel: o mundo agora é desenhado na resolução cheia (antes era metade, esticado). Nas Opções da pausa dá para voltar à resolução leve, para PC fraco.
- Raios de sol: com o sol baixo (manhã cedo e fim da tarde) a luz escorre em raios a partir dele na tela, dourados de manhã e avermelhados à tarde; somem com o céu fechado, a chuva, debaixo de teto e na caverna. Brilho em volta do que é muito claro (sol, céu, fogo).
- Manhã dourada e mais forte; a tarde ficou mais vermelha (luz, céu e cores); o dia um pouco mais saturado.
- Neblina da manhã só em alguns dias: forte em uns, fraca em outros e quase nada no resto (sorteado pelo dia).
- Ciclo das hordas: nos dias antes da noite vermelha (a partir de uns 3,5 dias antes) a cor lava, o céu acinzenta, a névoa cresce e não vai embora e a luz enfraquece. Na noite vermelha sobem brasas e cinzas no ar em volta do jogador. Na manhã depois dela, amanhecer dourado, céu limpo e raios de sol mais fortes.

Escolhas minhas: as cores e forças de cada momento, a chance da neblina (35% forte, 25% fraca, 40% quase nada) e quanto antes a tensão começa.

### Correção dele (Ex 0.25.1)

- A noite vermelha estava escura demais. Agora ela é clara de vermelho: a lua vermelha ilumina quase o dobro, a luz em volta é vermelha e mais forte, o céu e a névoa ficaram num vermelho mais vivo, e a névoa da tensão baixa nessa noite (a horda tem que ser vista chegando). Medido: a noite vermelha ficou umas 2,5 vezes mais clara que uma noite comum.

## Agricultura (Co 0.26.0, 9/dez/2026)

Regras dele:
- Enxada de madeira, de pedra e de ferro (receitas propostas por mim, para ele aprovar). A enxada ara a terra, igual no Minecraft.
- A planta precisa de água: rio, lago ou represa a até 3 blocos, ou chuva (chovendo, não precisa de água perto).
- 4 culturas: milho, abóbora, trigo e melancia. Milho, abóbora e melancia se comem crus; milho e abóbora também assam; 20 trigos fazem 1 pão cru, que assa e vira pão. Assam na fogueira e na fornalha.
- Sementes: cortando as graminhas (agora quebram): 5% milho, 6% trigo, 4% melancia, 6% abóbora.
- Colheita: 2 sementes e o fruto; o milho dá até 2.
- Abóbora e melancia: rama, que solta o fruto num bloco do lado (igual Minecraft).
- Tempo para crescer: 2 a 4 dias.

Escolhas minhas:
- Enxadas: madeira = 2 cabos + 2 madeiras refinadas (na mão, durabilidade 56); pedra = 2 cabos + 2 pedras + 1 resina (na bancada, 88); ferro = 2 cabos + 2 chapas + 1 resina (na bancada de pedra; 184, ou 312 com cabo de ferro). Ela ara só a terra ou a grama com ar em cima, mirando de cima; cada vez gasta 1 de durabilidade. Como arma é fraca (4, 6 e 8).
- Tempos com água: trigo 2 dias, milho 3 dias, rama de abóbora e de melancia 3 dias; a rama madura solta um fruto por dia, um de cada vez, num bloco vizinho de terra, grama ou terra arada com ar em cima.
- Sem água a planta para de crescer e murcha (encolhe e tomba), mas não morre; com água volta.
- Colher verde devolve 1 semente. O fruto da rama dá o fruto e 2 sementes; a rama madura quebrada dá 2 sementes. Se a terra embaixo deixar de ser arada (cavaram), a planta solta a semente.
- Comidas: milho 5 (assado 12), abóbora 6 (assada 16), melancia 10, pão 35. Tempos no fogo: milho 30 s, abóbora 50 s, pão 45 s. Pão cru e trigo não se comem.
- A terra arada é um bloco marrom-escuro; dá terra ao cavar.
- O livro de receitas ganhou a aba Lavoura.

## Horda maior (Cb 0.26.1, 9/dez/2026)

- Pedido dele: a noite vermelha bem hardcore. Cada onda agora tem de 11 a 44 bichos (antes 4 a 11). Na primeira noite vermelha (3 ondas) são de 33 a 132 bichos.

## Portais da horda (Cb 0.27.0, 9/dez/2026)

Regras dele:
- A horda não nasce mais do nada: ela sai de portais.
- O portal pode abrir no chão ou no ar, com tamanho de 3 a 7 m.
- Não pode ser destruído.
- Solta de 1 a 4 bichos por segundo.
- Sem aviso sonoro.
- Abre de 64 a 220 m do jogador, de qualquer direção.
- De 1 a 7 portais por onda.

Escolhas minhas:
- Visual: um disco vermelho girando dentro de um anel de pedras escuras, com brasas subindo e uma luz vermelha em volta. Abre crescendo e fecha encolhendo quando o último bicho sai.
- 35% de chance de abrir no ar, de 4 a 14 m acima do chão; os bichos que saem dele caem.
- A onda é dividida entre os portais (cada um solta a sua parte) e cada portal sorteia o próprio ritmo de 1 a 4 por segundo.
- O portal abre virado para o jogador e não abre em cima da água.
- A corneta que avisava a horda não toca mais.

## Pesquisa no livro de receitas (Co 0.27.1, 9/dez/2026)

Pedido dele: pesquisar receitas no livro por palavras-chave.

Escolhas minhas:
- O campo fica em cima, à direita, com uma lupa. Clica nele ou aperta F (ou /) para escrever.
- Não liga para acento nem maiúscula ("pao" acha "Pão"). Com várias palavras, a receita precisa ter todas.
- Procura em todas as abas: no nome do que sai, no nome do que entra, no lugar onde se faz e no nome da aba. Primeiro vêm as receitas que fazem o item, depois as que só usam ele.
- Mostra quantas receitas achou. Clicar numa aba (ou cima/baixo no teclado) limpa a pesquisa.
- Enter ou Esc saem do campo sem apagar a pesquisa; o X do campo apaga.

## Correções (Co 0.27.2, 9/dez/2026)

Pedidos dele:
- Bater e quebrar com qualquer item na mão. Agora material (couro, tora, pedra solta...) bate e quebra como a mão vazia. Comida com a vida cheia, semente fora da terra arada e peça que não cabe ali também batem.
- Não conseguia usar a fogueira. Agora qualquer uma das mãos abre a fogueira, a fornalha e a bancada com o clique, e a fogueira se acha mesmo com capim ou planta na frente do raio da mira.
- Os mobs agressivos não desmontam mais com fogueira nem tocha: só a luz do sol deixa o esqueleto em crânio e a aranha no casulo.
- Arco: 2 cabos + 4 linhas (antes 2 toras). Flecha: 1 cabo dá 3 flechas (antes 1 tora).

Escolhas minhas:
- Segurando o botão logo depois de usar um item (comeu, plantou), espera quase meio segundo antes de começar a bater, para não quebrar o que acabou de pôr. No modo B, segurar não quebra.
- A tocha continua não deixando nascer bicho agressivo perto dela (só não acalma quem já está ali).
- Quadradinhos escuros na sombra: o chão agora faz sombra dos dois lados, o que fecha as frestas por onde o sol baixo podia vazar entre os blocos. Não consegui repetir o defeito aqui, então pode não ser isso.

## Fogo e vida (Ex 0.28.0, 9/dez/2026)

Pedidos dele (com as respostas dele às minhas perguntas):
- Lava: textura bem feita, dano forte, põe fogo em volta, escorre como a água, só que mais grossa e lenta. Aparece em lagos nas cavernas fundas, em crateras de vulcão nas montanhas e em poças raras na superfície (deserto e montanha).
- Fogo: queima árvores, capim, construções de madeira e itens no chão. A chuva apaga.
- Enxofre: veios de 2 a 18 blocos nas montanhas ou perto da lava. 1 enxofre = 2 pólvoras.
- Pólvora: vai no chão e pega fogo; amontoada explode. A explosão abre cratera, solta os blocos como item, machuca quem está perto e, se for muita, arremessa o jogador e os bichos.
- Sílex: veios de 2 a 6 blocos nos rios e nos desertos. 1 sílex + 1 lingote de ferro = isqueiro (durabilidade 32). O isqueiro põe fogo em árvore (seca ou não), madeira, pólvora ou no chão.
- Árvores de fruta (macieira e laranjeira): só dão fruta adultas.
- Ciclo das árvores: muda 3 dias, jovem 6, adulta 21, depois seca e fica seca até ser cortada ou queimada. As do mundo começam com idades sorteadas, e a adulta solta mudas que pegam no chão e viram árvores (fecha o ciclo).
- Chuva enche os buracos de água devagar; pouca água seca com o sol, muita vira lago e fica.
- Troll Rejeitado: vida 90, dano 10, atira pedras até 7 blocos, mais baixo que o jogador, anda devagar, o sol não faz nada com ele (continua atrás do jogador), abre portas e porteiras. Aparece de noite, como os esqueletos, e sai dos portais da horda.
- Coelhanos: povo meio coelho, meio gente. 70% das florestas têm uma vila, de 4 a 12 moradores. Casas de madeira simples e pequenas (2 x 2, piso e teto retos), algumas com bancada dentro. Três ofícios, que mudam a roupa: fazendeiro (planta e colhe em volta de um lago cavado perto das casas, vai lá de verdade, larga a comida no chão para os outros; luta de machado), construtor (quando nasce alguém, eles se juntam, cortam madeira e fazem a casa nova; foge e não luta), protetor (lança, ronda a vila). Têm bolsa e pegam itens. Macho mais musculoso; fêmea com mais busto e quadril. Bem alimentados, se juntam; 9 dias depois nasce um filhote (50% cada sexo, 1/3 cada ofício); a mãe pode de novo 5 dias depois. Neutros: só revidam se atacados.
- Fome do jogador: a comida cura e mata a fome; a barra cheia esvazia em 1 dia; com a barra cheia, a vida volta 1 por segundo; vazia, cai 1 por segundo.

Escolhas minhas:
- Lava: 24 de dano por segundo dentro dela e 6 s pegando fogo depois de sair (2 por segundo); dentro dela anda a 40%. Anda para o lado só com camada grossa (a partir de um terço de bloco) e bem mais devagar que a água. Encostou em água, vira pedra. Item que cai nela queima. A cada 3 s ela acende o que queima em volta. Os lugares: um a cada ~420 m em parte das regiões; vulcão (cratera de 4 a 7 m, com borda de pedra) nas montanhas, poça (2 a 3 m) no deserto e às vezes na savana, e salão na caverna (lago de 4 a 8 m, 16 a 26 m embaixo do chão) no resto. A cova é cavada quando o jogador chega perto, uma vez só.
- Fogo: árvore queima uns 26 s e vira 1 a 3 carvões no chão; capim 5 s; madeira 22 s (a construção some sem devolver nada); o chão (isqueiro sem nada em volta) 9 s. A cada 1,6 s, 32% de chance de pular a até 2,6 m (árvore pula mais longe). Até 48 focos ao mesmo tempo. Quem fica no fogo leva 6 por segundo e sai pegando fogo (2 por segundo, 4 s); entrar na água apaga. Com chuva o fogo apaga 6 vezes mais rápido e não pula.
- Pólvora: a partir de 4 montinhos encostados (até 1,6 m um do outro) explode; menos que isso só queima. Raio de 1,3 m + 0,32 m por monte (até 7 m); dano de 7 por monte, menos com a distância; arremessa a partir de 8 montes. Dos blocos quebrados volta 60%. Construções no raio levam o golpe.
- Isqueiro: alcance de 4 m; cada riscada gasta 1. Só no clique (segurar não risca).
- Frutas: maçã cura 6 e laranja 7 (e matam a fome: comida mata 1,5 vez o que cura, se não disser outra coisa). A árvore de fruta adulta solta ~1 fruta por dia embaixo dela (no máximo 3 no chão). As árvores de fruta nascem na floresta, no campo e na savana, num sorteio à parte (não mexe no lugar das árvores de antes).
- Árvore jovem: metade do tamanho; a muda do mundo não tem tronco. Toda árvore adulta perto do jogador tem 8% de chance por dia de soltar uma muda a 3 a 9 m (terra ou grama livre); a muda segue o ciclo e precisa de água só enquanto é muda. A muda plantada pelo jogador também segue o ciclo agora (era 3 dias até árvore e ficava para sempre). A árvore seca dá 2 a 4 madeiras; a jovem 1 a 2.
- Fome: com a barra acima de 80% a vida volta 1 por segundo (a barra cheia de verdade só dura um instante). A barra fica embaixo do fôlego, cor de trigo, e pisca quando vazia.
- Chuva nos buracos: só os buracos cavados abertos para o céu; ~0,006 bloco por segundo com chuva forte (mais a chuva que já caía na água parada). Água da chuva com menos de 1,5 bloco de fundura seca de dia (~0,006 por segundo); com mais, fica.
- Troll: 1,3 m; velocidade 1,5 m/s (o esqueleto anda 2,4); atira uma pedra a cada 2,8 s quando está entre 2,6 e 7 m; 20% das vezes que um bando ia nascer de noite, nasce um troll sozinho; 12% dos bichos que saem dos portais são trolls. Deixa 2 a 4 pedras e às vezes couro.
- Coelhanos: vida 40 (filhote 18); filhote cresce em 6 dias e segue a mãe; gastam 70% da barra de fome por dia; comem abaixo de 45; pensam em filhote acima de 60; no máximo 12 por vila. Fazendeiro dá 5 de dano, protetor 8. A vila fica brava com o jogador por ~3,5 minutos se ele bater em alguém dela. De noite vão para casa (o protetor continua rondando). Vila: praça com o laguinho (3 x 3, raso) no meio e a roça em volta (16 canteiros de milho e trigo); até 6 casas a 11 m do meio, com a porta virada para a praça; o chão das casas é aplainado e as árvores do lugar somem. Casa nova: 16 peças, 1 madeira cada; cada árvore cortada dá 4 madeiras. Os moradores só existem perto do jogador; longe ficam guardados.
- Arte: modelos novos de enxofre, sílex, pólvora (saquinho e montinho no chão), isqueiro, maçã, laranja, macieira, laranjeira, árvore seca, pinheiro seco, troll e os 6 coelhanos (macho e fêmea de cada ofício).

Correção dele (junto): o golpe do jogador não atravessa mais parede, bloco nem construção (precisa enxergar o meio do corpo ou a cabeça do bicho).

### Correção dele (Ex 0.28.1)

- Com chuva a água viva ficava mexendo e abrindo buracos, o jogo travava em cima de represa e a vila dos coelhanos alagava. Causa: a chuva acordava toda a água viva e jogava água em cima dela sem parar (transbordava). Agora a chuva só enche o que foi cavado e aberto para o céu, até a boca do buraco (nunca transborda), devagar: ~0,006 bloco por segundo por célula com chuva forte. Os lagos que baixaram enchem de volta até o nível de antes (não passam). O laguinho da vila fica cheio, sem alagar.
