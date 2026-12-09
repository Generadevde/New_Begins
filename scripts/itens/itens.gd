class_name Itens
extends RefCounted
## Tabela dos itens do jogo. Um item novo é uma linha nova aqui e um ícone em
## arte/itens/.
##
##   nome     como aparece para o jogador
##   icone    imagem (também usada no chão)
##   pilha    quantos cabem num espaço da barra
##   cura     vida que devolve ao ser comido (0 = não se come)
##   equipa   onde se veste: "cabeca", "tronco", "pernas", "maos" ou
##            "acessorio" (anéis e brincos). Sem ele, não se equipa.
##   duas_maos  true se o item ocupa as duas mãos (a outra mão pega junto)
##   bloco    true se, na mão, o clique põe um bloco de 50 cm dele no chão
##            (o material vem de Subsolo.MAT_DO_ITEM)
##   arma     golpe com o item: {"dano", "recarga" (segundos entre golpes),
##            "alcance" (metros a partir dos olhos; o soco alcança 1,9),
##            "golpe" (animação: "estocada" fura para a frente, "diagonal"
##            corta de cima para baixo), "bonus_madeira" (opcional: dano vezes
##            isso em árvores e coisas de madeira)}
##   luz      ilumina (na mão e posta no chão): {"raio" (metros), "forca" (1 =
##            claro como o dia bem do lado)}. Ver FonteDeLuz e Iluminacao.
##   constroi o que vira quando, segurando o item, se clica no chão
##            (ver Construcao)
##   de_onde  como se consegue na natureza (texto do catálogo; os que saem
##            de receita o catálogo acha sozinho)
##   cava     ferramenta de cavar: força em "solo" (terra, areia, argila) e
##            em "pedra" (pedra, carvão). 1 = buraco cheio de uma vez; sem
##            força num grupo, não cava ele. A mão vazia cava solo com 0,5.
##   modelo   modelo 3D (.glb em modelos/itens/): na mão e no chão
##   dura     durabilidade: quantos golpes (ou tiros) aguenta. Soma das partes:
##            madeira 28, pedra 60, ferro 156. Sem ele, não gasta.
##   arco     arco: {"dano" (do arco; soma com o da flecha e multiplica pela
##            puxada)}. Ver Arco.
##   flecha   munição do arco: {"dano"}
##   armadura o que vestir dá: {"vida" (a mais), "resistencia" (fração do dano
##            que deixa de entrar, 0,02 = 2%)}
##   na_mao   como a mão segura: {"giro" (graus em x, y, z, a partir do
##            item em pé no punho), "desvio" (metros, nos eixos do punho),
##            "escala", "entre_maos" (itens de duas mãos: metros ao longo do
##            cabo, da mão direita até a esquerda)}. Sem ele, NA_MAO.

const DADOS := {
	"linguica": {"nome": "Linguiça", "icone": "res://arte/itens/linguica.png", "de_onde": "Cai dos javalis quando morrem (fêmea 2 a 5, macho 1 a 4, leitão 1).", "pilha": 20, "cura": 10.0,
		"assa": {"vira": "linguica_assada", "tempo": 40.0},
		"modelo": "res://modelos/itens/linguica.glb", "na_mao": {"giro": Vector3(-55, 0, 20)}},
	"carne_bovina": {"nome": "Carne bovina", "icone": "res://arte/itens/carne_bovina.png", "de_onde": "Cai dos bovinos quando morrem (vaca 2 a 5, boi 1 a 4, bezerro 1).", "pilha": 20, "cura": 14.0,
		"assa": {"vira": "carne_bovina_assada", "tempo": 60.0},
		"modelo": "res://modelos/itens/carne_bovina.glb", "na_mao": {"giro": Vector3(-30, 0, 15)}},
	"carne_frango": {"nome": "Carne de frango", "icone": "res://arte/itens/carne_frango.png", "de_onde": "Cai dos galináceos quando morrem (galinha e galo 1 a 2, pintinho 1).", "pilha": 20, "cura": 8.0,
		"assa": {"vira": "carne_frango_assada", "tempo": 45.0},
		"modelo": "res://modelos/itens/carne_frango.glb", "na_mao": {"giro": Vector3(-20, 0, 10)}},
	"ovo": {"nome": "Ovo", "icone": "res://arte/itens/ovo.png", "de_onde": "Do ninho da galinha (botão direito mirando nele).", "pilha": 16, "cura": 4.0,
		"assa": {"vira": "ovo_cozido", "tempo": 25.0},
		"modelo": "res://modelos/itens/ovo.glb", "na_mao": {"giro": Vector3(0, 0, 0)}},
	"madeira": {"nome": "Tora de madeira", "icone": "res://arte/itens/madeira.png", "de_onde": "Cai da árvore derrubada (3 a 8 por árvore): bate até ela cair e continua batendo no tronco.", "pilha": 20, "queima": 60.0,
		"modelo": "res://modelos/itens/madeira.glb", "na_mao": {"giro": Vector3(-15, 0, 0)}},
	"pedra": {"nome": "Pedra", "icone": "res://arte/itens/pedra.png", "de_onde": "Espalhada pelo chão, mais nas planícies e montanhas: botão direito para pegar.", "pilha": 20, "bloco": true,
		"modelo": "res://modelos/itens/pedra.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.05, 0.01)}},
	"madeira_refinada": {"nome": "Madeira refinada", "icone": "res://arte/itens/madeira_refinada.png", "pilha": 20,
		"modelo": "res://modelos/itens/madeira_refinada.glb", "na_mao": {"giro": Vector3(-20, 0, 0)}},
	"cabo": {"nome": "Cabo de madeira", "icone": "res://arte/itens/cabo.png", "pilha": 20,
		"modelo": "res://modelos/itens/cabo.glb", "na_mao": {"giro": Vector3(-30, 0, 0)}},
	"muda": {"nome": "Muda de árvore", "icone": "res://arte/itens/muda.png", "de_onde": "Às vezes, ao cortar uma árvore. Plante na terra: cresce com chuva ou perto de água; sem água, seca.",
		"pilha": 10, "constroi": "muda", "modelo": "res://modelos/flora/muda.glb", "na_mao": {"giro": Vector3(0, 0, 0), "escala": 0.6}},
	"resina": {"nome": "Resina vegetal", "icone": "res://arte/itens/resina.png", "de_onde": "Quebrando os arbustos (2 a 4 por arbusto).", "pilha": 20, "queima": 30.0,
		"modelo": "res://modelos/itens/resina.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.045, 0.01)}},
	"faca": {"nome": "Faca simples", "icone": "res://arte/itens/faca.png", "pilha": 1, "dura": 88,
		"arma": {"dano": 8.0, "recarga": 0.8, "alcance": 1.9, "golpe": "estocada"},
		"modelo": "res://modelos/itens/faca.glb", "na_mao": {"giro": Vector3(-25, 0, 0)}},
	"machado_de_pedra": {"nome": "Machado de pedra", "icone": "res://arte/itens/machado_de_pedra.png", "pilha": 1, "dura": 88, "duas_maos": true,
		"arma": {"dano": 20.0, "recarga": 1.5, "alcance": 2.9, "golpe": "diagonal", "bonus_madeira": 1.3},
		"modelo": "res://modelos/itens/machado_de_pedra.glb", "na_mao": {"entre_maos": 0.34}},
	"lanca": {"nome": "Lança", "icone": "res://arte/itens/lanca.png", "pilha": 1, "dura": 88, "duas_maos": true,
		"arma": {"dano": 15.0, "recarga": 1.2, "alcance": 3.9, "golpe": "estocada"},
		"modelo": "res://modelos/itens/lanca.glb", "na_mao": {"entre_maos": 0.5}},
	"presa": {"nome": "Presa de javali", "icone": "res://arte/itens/presa.png", "de_onde": "Cai do javali macho quando ele morre (1 a 2).", "pilha": 20,
		"modelo": "res://modelos/itens/presa.glb", "na_mao": {"giro": Vector3(-20, 0, 0)}},
	"terra": {"nome": "Terra", "icone": "res://arte/itens/terra.png", "de_onde": "Cavando o chão (pá, ou devagar com a mão).", "pilha": 40, "bloco": true,
		"modelo": "res://modelos/itens/terra.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.05, 0.01)}},
	"areia": {"nome": "Areia", "icone": "res://arte/itens/areia.png", "de_onde": "Cavando o chão das praias e desertos.", "pilha": 40, "bloco": true,
		"modelo": "res://modelos/itens/areia.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.05, 0.01)}},
	"argila": {"nome": "Argila", "icone": "res://arte/itens/argila.png", "de_onde": "Em bolsões na terra, logo abaixo do chão.", "pilha": 40, "bloco": true,
		"modelo": "res://modelos/itens/argila.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.05, 0.01)}},
	"carvao": {"nome": "Carvão", "icone": "res://arte/itens/carvao.png", "de_onde": "Veios escuros dentro da pedra: quebre com a picareta (fundo no chão e nas cavernas).", "pilha": 40, "bloco": true, "queima": 120.0,
		"modelo": "res://modelos/itens/carvao.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.05, 0.01)}},
	"pa": {"nome": "Pá de pedra", "icone": "res://arte/itens/pa.png", "pilha": 1, "dura": 88, "duas_maos": true, "cava": {"solo": 1.0},
		"arma": {"dano": 6.0, "recarga": 0.7, "alcance": 3.2, "golpe": "cavada"},
		"modelo": "res://modelos/itens/pa.glb", "na_mao": {"escala": 0.85, "entre_maos": 0.16}},
	"picareta": {"nome": "Picareta de pedra", "icone": "res://arte/itens/picareta.png", "pilha": 1, "dura": 88, "duas_maos": true, "cava": {"solo": 0.7, "pedra": 0.9},
		"arma": {"dano": 12.0, "recarga": 0.9, "alcance": 3.2, "golpe": "diagonal"},
		"modelo": "res://modelos/itens/picareta.glb", "na_mao": {"escala": 0.6, "entre_maos": 0.3}},
	"tocha": {"nome": "Tocha", "icone": "res://arte/itens/tocha.png", "pilha": 20, "constroi": "tocha", "luz": {"raio": 9.0, "forca": 1.0},
		"modelo": "res://modelos/itens/tocha.glb", "na_mao": {"giro": Vector3(-38, 0, 18), "escala": 0.7}},
	"piso_madeira": {"nome": "Piso de madeira", "icone": "res://arte/itens/piso_madeira.png", "pilha": 10, "constroi": "piso_madeira",
		"modelo": "res://modelos/pecas/piso_madeira.glb", "na_mao": {"giro": Vector3(-20, 0, 0), "escala": 0.07, "desvio": Vector3(0, 0.07, 0)}},
	"cerca_madeira": {"nome": "Cerca de madeira", "icone": "res://arte/itens/cerca_madeira.png", "pilha": 20, "constroi": "cerca_madeira",
		"modelo": "res://modelos/pecas/cerca.glb", "na_mao": {"giro": Vector3(-10, 30, 0), "escala": 0.16, "desvio": Vector3(0, 0.02, 0)}},
	"porteira_madeira": {"nome": "Porteira de madeira", "icone": "res://arte/itens/porteira_madeira.png", "pilha": 10, "constroi": "porteira_madeira",
		"modelo": "res://modelos/pecas/porteira_inteira.glb", "na_mao": {"giro": Vector3(-10, 30, 0), "escala": 0.16, "desvio": Vector3(0, 0.02, 0)}},
	"piso_pedra": {"nome": "Piso de pedra", "icone": "res://arte/itens/piso_pedra.png", "pilha": 10, "constroi": "piso_pedra",
		"modelo": "res://modelos/pecas/piso_pedra.glb", "na_mao": {"giro": Vector3(-20, 0, 0), "escala": 0.07, "desvio": Vector3(0, 0.07, 0)}},
	"parede_madeira": {"nome": "Parede de madeira", "icone": "res://arte/itens/parede_madeira.png", "pilha": 10, "constroi": "parede_madeira",
		"modelo": "res://modelos/pecas/parede_madeira.glb", "na_mao": {"giro": Vector3(-20, 0, 0), "escala": 0.07, "desvio": Vector3(0, 0.07, 0)}},
	"parede_pedra": {"nome": "Parede de pedra", "icone": "res://arte/itens/parede_pedra.png", "pilha": 10, "constroi": "parede_pedra",
		"modelo": "res://modelos/pecas/parede_pedra.glb", "na_mao": {"giro": Vector3(-20, 0, 0), "escala": 0.07, "desvio": Vector3(0, 0.07, 0)}},
	"teto_madeira": {"nome": "Teto de madeira", "icone": "res://arte/itens/teto_madeira.png", "pilha": 10, "constroi": "teto_madeira",
		"modelo": "res://modelos/pecas/teto_madeira.glb", "na_mao": {"giro": Vector3(-20, 0, 0), "escala": 0.07, "desvio": Vector3(0, 0.07, 0)}},
	"teto_pedra": {"nome": "Teto de pedra", "icone": "res://arte/itens/teto_pedra.png", "pilha": 10, "constroi": "teto_pedra",
		"modelo": "res://modelos/pecas/teto_pedra.glb", "na_mao": {"giro": Vector3(-20, 0, 0), "escala": 0.07, "desvio": Vector3(0, 0.07, 0)}},
	"telhado_madeira": {"nome": "Telhado de madeira", "icone": "res://arte/itens/telhado_madeira.png", "pilha": 10, "constroi": "telhado_madeira",
		"modelo": "res://modelos/pecas/telhado_madeira.glb", "na_mao": {"giro": Vector3(-20, 0, 0), "escala": 0.07, "desvio": Vector3(0, 0.07, 0)}},
	"telhado_pedra": {"nome": "Telhado de pedra", "icone": "res://arte/itens/telhado_pedra.png", "pilha": 10, "constroi": "telhado_pedra",
		"modelo": "res://modelos/pecas/telhado_pedra.glb", "na_mao": {"giro": Vector3(-20, 0, 0), "escala": 0.07, "desvio": Vector3(0, 0.07, 0)}},
	# --- 0.13.0 ---
	"carne_bovina_assada": {"nome": "Carne bovina assada", "icone": "res://arte/itens/carne_bovina_assada.png", "de_onde": "Assando carne bovina na fogueira ou na fornalha.", "pilha": 20, "cura": 24.5,
		"modelo": "res://modelos/itens/carne_bovina_assada.glb", "na_mao": {"giro": Vector3(-30, 0, 15)}},
	"carne_frango_assada": {"nome": "Frango assado", "icone": "res://arte/itens/carne_frango_assada.png", "de_onde": "Assando carne de frango na fogueira ou na fornalha.", "pilha": 20, "cura": 14.0,
		"modelo": "res://modelos/itens/carne_frango_assada.glb", "na_mao": {"giro": Vector3(-20, 0, 10)}},
	"linguica_assada": {"nome": "Linguiça assada", "icone": "res://arte/itens/linguica_assada.png", "de_onde": "Assando linguiça na fogueira ou na fornalha.", "pilha": 20, "cura": 17.5,
		"modelo": "res://modelos/itens/linguica_assada.glb", "na_mao": {"giro": Vector3(-55, 0, 20)}},
	"ovo_cozido": {"nome": "Ovo cozido", "icone": "res://arte/itens/ovo_cozido.png", "de_onde": "Pondo um ovo na fogueira ou na fornalha.", "pilha": 16, "cura": 7.0,
		"modelo": "res://modelos/itens/ovo_cozido.glb", "na_mao": {"giro": Vector3(0, 0, 0)}},
	"teia": {"nome": "Teia", "icone": "res://arte/itens/teia.png", "de_onde": "Cai da aranha gigante quando ela morre (0 a 4).", "pilha": 40,
		"modelo": "res://modelos/itens/teia.glb", "na_mao": {"giro": Vector3(0, 0, 0)}},
	"espada": {"nome": "Espada enferrujada", "icone": "res://arte/itens/espada.png", "de_onde": "Às vezes cai do esqueleto que nasce com ela.", "pilha": 1, "dura": 120,
		"arma": {"dano": 14.0, "recarga": 1.0, "alcance": 2.6, "golpe": "diagonal"},
		"modelo": "res://modelos/itens/espada.glb", "na_mao": {"giro": Vector3(-30, 0, 0), "escala": 0.8}},
	"faca_presa": {"nome": "Faca de presa", "icone": "res://arte/itens/faca_presa.png", "pilha": 1, "dura": 88,
		"arma": {"dano": 16.0, "recarga": 0.8, "alcance": 1.9, "golpe": "estocada"},
		"modelo": "res://modelos/itens/faca_presa.glb", "na_mao": {"giro": Vector3(-25, 0, 0)}},
	"fogueira": {"nome": "Fogueira", "icone": "res://arte/itens/fogueira.png", "pilha": 10, "constroi": "fogueira",
		"modelo": "res://modelos/pecas/fogueira.glb", "na_mao": {"giro": Vector3(-10, 0, 0), "escala": 0.25, "desvio": Vector3(0, 0.04, 0)}},
	"fornalha": {"nome": "Fornalha de pedra", "icone": "res://arte/itens/fornalha.png", "pilha": 1, "constroi": "fornalha",
		"modelo": "res://modelos/pecas/fornalha.glb", "na_mao": {"giro": Vector3(-10, 30, 0), "escala": 0.16, "desvio": Vector3(0, 0.02, 0)}},
	"muro_pedra": {"nome": "Muro de pedra", "icone": "res://arte/itens/muro_pedra.png", "pilha": 20, "constroi": "muro_pedra",
		"modelo": "res://modelos/pecas/muro.glb", "na_mao": {"giro": Vector3(-10, 30, 0), "escala": 0.14, "desvio": Vector3(0, 0.02, 0)}},
	"porta_madeira": {"nome": "Porta de madeira", "icone": "res://arte/itens/porta_madeira.png", "pilha": 10, "constroi": "porta_madeira",
		"modelo": "res://modelos/pecas/porta_folha.glb", "na_mao": {"giro": Vector3(-10, 30, 0), "escala": 0.1, "desvio": Vector3(0, 0.02, 0)}},
	"espinhos": {"nome": "Espinhos", "icone": "res://arte/itens/espinhos.png", "pilha": 10, "constroi": "espinhos",
		"modelo": "res://modelos/pecas/espinhos.glb", "na_mao": {"giro": Vector3(-10, 30, 0), "escala": 0.18, "desvio": Vector3(0, 0.02, 0)}},
	"bancada": {"nome": "Bancada de trabalho primitiva", "icone": "res://arte/itens/bancada.png", "pilha": 1,
		"constroi": "bancada",
		"modelo": "res://modelos/itens/bancada.glb", "na_mao": {"giro": Vector3(0, 0, 0), "escala": 0.25, "desvio": Vector3(0, 0.05, 0)}},
	# --- Cb 0.22.0: arco, ferro e couro ---
	"linha": {"nome": "Linha", "icone": "res://arte/itens/linha.png", "de_onde": "Fiando teia de aranha (2 teias = 1 linha).", "pilha": 40,
		"modelo": "res://modelos/itens/linha.glb", "na_mao": {"giro": Vector3(0, 0, 0)}},
	"arco": {"nome": "Arco de madeira", "icone": "res://arte/itens/arco.png", "pilha": 1, "duas_maos": true, "dura": 56, "arco": {"dano": 6.0},
		"modelo": "res://modelos/itens/arco.glb", "na_mao": {"giro": Vector3(0, 0, 0)}},
	"flecha": {"nome": "Flecha de madeira", "icone": "res://arte/itens/flecha.png", "pilha": 40, "flecha": {"dano": 2.0},
		"modelo": "res://modelos/itens/flecha.glb", "na_mao": {"giro": Vector3(-30, 0, 0)}},
	"couro": {"nome": "Couro", "icone": "res://arte/itens/couro.png", "de_onde": "Cai das vacas e dos bois quando morrem (2 a 6); às vezes do esqueleto de armadura.", "pilha": 40,
		"modelo": "res://modelos/itens/couro.glb", "na_mao": {"giro": Vector3(-20, 0, 0)}},
	"minerio_ferro": {"nome": "Minério de ferro", "icone": "res://arte/itens/minerio_ferro.png", "de_onde": "Veios de pedra com manchas de ferrugem, no fundo do chão e nas cavernas: quebre com a picareta.", "pilha": 40, "bloco": true,
		"assa": {"vira": "lingote_ferro", "tempo": 50.0, "so_fornalha": true},
		"modelo": "res://modelos/itens/minerio_ferro.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.05, 0.01)}},
	"enxofre": {"nome": "Enxofre", "icone": "res://arte/itens/enxofre.png", "de_onde": "Veios amarelos de 2 a 18 blocos nas montanhas e em volta da lava: quebre com a picareta.", "pilha": 40, "bloco": true,
		"modelo": "res://modelos/itens/enxofre.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.05, 0.01)}},
	"silex": {"nome": "Sílex", "icone": "res://arte/itens/silex.png", "de_onde": "Veios pequenos (2 a 6 blocos) no fundo dos rios e na areia dos desertos: quebre com a picareta.", "pilha": 40, "bloco": true,
		"modelo": "res://modelos/itens/silex.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.05, 0.01)}},
	"polvora": {"nome": "Pólvora", "icone": "res://arte/itens/polvora.png", "pilha": 40, "constroi": "polvora",
		"modelo": "res://modelos/itens/polvora.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.04, 0.01)}},
	"isqueiro": {"nome": "Isqueiro", "icone": "res://arte/itens/isqueiro.png", "pilha": 1, "acende": true, "dura": 32,
		"modelo": "res://modelos/itens/isqueiro.glb", "na_mao": {"giro": Vector3(-20, 0, 0), "desvio": Vector3(0, 0.03, 0.01)}},
	"maca": {"nome": "Maçã", "icone": "res://arte/itens/maca.png", "de_onde": "Cai das macieiras adultas.", "pilha": 40, "cura": 6.0,
		"modelo": "res://modelos/itens/maca.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.04, 0.01)}},
	"laranja": {"nome": "Laranja", "icone": "res://arte/itens/laranja.png", "de_onde": "Cai das laranjeiras adultas.", "pilha": 40, "cura": 7.0,
		"modelo": "res://modelos/itens/laranja.glb", "na_mao": {"giro": Vector3(0, 0, 0), "desvio": Vector3(0, 0.04, 0.01)}},
	"lingote_ferro": {"nome": "Lingote de ferro", "icone": "res://arte/itens/lingote_ferro.png", "de_onde": "Derretendo minério de ferro na fornalha (a fogueira não esquenta o bastante).", "pilha": 40,
		"modelo": "res://modelos/itens/lingote_ferro.glb", "na_mao": {"giro": Vector3(-20, 0, 0)}},
	"cabo_ferro": {"nome": "Cabo de ferro", "icone": "res://arte/itens/cabo_ferro.png", "pilha": 20,
		"modelo": "res://modelos/itens/cabo_ferro.glb", "na_mao": {"giro": Vector3(-30, 0, 0)}},
	"chapa_ferro": {"nome": "Chapa de ferro", "icone": "res://arte/itens/chapa_ferro.png", "pilha": 20,
		"modelo": "res://modelos/itens/chapa_ferro.glb", "na_mao": {"giro": Vector3(-60, 0, 0)}},
	"bancada_pedra": {"nome": "Bancada de pedra", "icone": "res://arte/itens/bancada_pedra.png", "pilha": 1, "constroi": "bancada_pedra",
		"modelo": "res://modelos/itens/bancada_pedra.glb", "na_mao": {"giro": Vector3(0, 0, 0), "escala": 0.22, "desvio": Vector3(0, 0.05, 0)}},
	"capuz_couro": {"nome": "Capuz de couro", "icone": "res://arte/itens/capuz_couro.png", "pilha": 1, "equipa": "cabeca", "armadura": {"vida": 5.0, "resistencia": 0.02},
		"modelo": "res://modelos/itens/capuz_couro.glb", "na_mao": {"giro": Vector3(0, 0, 0)}},
	"colete_couro": {"nome": "Colete de couro", "icone": "res://arte/itens/colete_couro.png", "pilha": 1, "equipa": "tronco", "armadura": {"vida": 15.0, "resistencia": 0.04},
		"modelo": "res://modelos/itens/colete_couro.glb", "na_mao": {"giro": Vector3(0, 0, 0), "escala": 0.7}},
	"calcas_couro": {"nome": "Calças de couro", "icone": "res://arte/itens/calcas_couro.png", "pilha": 1, "equipa": "pernas", "armadura": {"vida": 10.0, "resistencia": 0.03},
		"modelo": "res://modelos/itens/calcas_couro.glb", "na_mao": {"giro": Vector3(0, 0, 0), "escala": 0.7}},
	"sapatos_couro": {"nome": "Sapatos de couro", "icone": "res://arte/itens/sapatos_couro.png", "pilha": 1, "equipa": "pes", "armadura": {"vida": 2.0, "resistencia": 0.03},
		"modelo": "res://modelos/itens/sapatos_couro.glb", "na_mao": {"giro": Vector3(0, 0, 0)}},
	"faca_ferro": {"nome": "Faca de ferro (cabo de madeira)", "icone": "res://arte/itens/faca_ferro.png", "pilha": 1, "dura": 184, "arma": {"dano": 12.0, "recarga": 0.75, "alcance": 1.9, "golpe": "estocada"},
		"modelo": "res://modelos/itens/faca_ferro.glb", "na_mao": {"giro": Vector3(-25, 0, 0)}},
	"faca_ferro_cf": {"nome": "Faca de ferro (cabo de ferro)", "icone": "res://arte/itens/faca_ferro.png", "pilha": 1, "dura": 312, "arma": {"dano": 12.0, "recarga": 0.75, "alcance": 1.9, "golpe": "estocada"},
		"modelo": "res://modelos/itens/faca_ferro.glb", "na_mao": {"giro": Vector3(-25, 0, 0)}},
	"machado_ferro": {"nome": "Machado de ferro (cabo de madeira)", "icone": "res://arte/itens/machado_ferro.png", "pilha": 1, "duas_maos": true, "dura": 184, "arma": {"dano": 30.0, "recarga": 1.4, "alcance": 2.9, "golpe": "diagonal", "bonus_madeira": 1.5},
		"modelo": "res://modelos/itens/machado_ferro.glb", "na_mao": {"entre_maos": 0.34}},
	"machado_ferro_cf": {"nome": "Machado de ferro (cabo de ferro)", "icone": "res://arte/itens/machado_ferro.png", "pilha": 1, "duas_maos": true, "dura": 312, "arma": {"dano": 30.0, "recarga": 1.4, "alcance": 2.9, "golpe": "diagonal", "bonus_madeira": 1.5},
		"modelo": "res://modelos/itens/machado_ferro.glb", "na_mao": {"entre_maos": 0.34}},
	"lanca_ferro": {"nome": "Lança de ferro (cabo de madeira)", "icone": "res://arte/itens/lanca_ferro.png", "pilha": 1, "duas_maos": true, "dura": 184, "arma": {"dano": 22.0, "recarga": 1.1, "alcance": 3.9, "golpe": "estocada"},
		"modelo": "res://modelos/itens/lanca_ferro.glb", "na_mao": {"entre_maos": 0.5}},
	"lanca_ferro_cf": {"nome": "Lança de ferro (cabo de ferro)", "icone": "res://arte/itens/lanca_ferro.png", "pilha": 1, "duas_maos": true, "dura": 312, "arma": {"dano": 22.0, "recarga": 1.1, "alcance": 3.9, "golpe": "estocada"},
		"modelo": "res://modelos/itens/lanca_ferro.glb", "na_mao": {"entre_maos": 0.5}},
	"pa_ferro": {"nome": "Pá de ferro (cabo de madeira)", "icone": "res://arte/itens/pa_ferro.png", "pilha": 1, "duas_maos": true, "dura": 184, "cava": {"solo": 1.0}, "arma": {"dano": 9.0, "recarga": 0.55, "alcance": 3.2, "golpe": "cavada"},
		"modelo": "res://modelos/itens/pa_ferro.glb", "na_mao": {"escala": 0.85, "entre_maos": 0.16}},
	"pa_ferro_cf": {"nome": "Pá de ferro (cabo de ferro)", "icone": "res://arte/itens/pa_ferro.png", "pilha": 1, "duas_maos": true, "dura": 312, "cava": {"solo": 1.0}, "arma": {"dano": 9.0, "recarga": 0.55, "alcance": 3.2, "golpe": "cavada"},
		"modelo": "res://modelos/itens/pa_ferro.glb", "na_mao": {"escala": 0.85, "entre_maos": 0.16}},
	"picareta_ferro": {"nome": "Picareta de ferro (cabo de madeira)", "icone": "res://arte/itens/picareta_ferro.png", "pilha": 1, "duas_maos": true, "dura": 184, "cava": {"solo": 0.9, "pedra": 1.0}, "arma": {"dano": 17.0, "recarga": 0.75, "alcance": 3.2, "golpe": "diagonal"},
		"modelo": "res://modelos/itens/picareta_ferro.glb", "na_mao": {"escala": 0.6, "entre_maos": 0.3}},
	"picareta_ferro_cf": {"nome": "Picareta de ferro (cabo de ferro)", "icone": "res://arte/itens/picareta_ferro.png", "pilha": 1, "duas_maos": true, "dura": 312, "cava": {"solo": 0.9, "pedra": 1.0}, "arma": {"dano": 17.0, "recarga": 0.75, "alcance": 3.2, "golpe": "diagonal"},
		"modelo": "res://modelos/itens/picareta_ferro.glb", "na_mao": {"escala": 0.6, "entre_maos": 0.3}},
	"espada_ferro": {"nome": "Espada de ferro (cabo de madeira)", "icone": "res://arte/itens/espada_ferro.png", "pilha": 1, "dura": 184, "arma": {"dano": 22.0, "recarga": 0.9, "alcance": 2.7, "golpe": "diagonal"},
		"modelo": "res://modelos/itens/espada_ferro.glb", "na_mao": {"giro": Vector3(-30, 0, 0), "escala": 0.8}},
	"espada_ferro_cf": {"nome": "Espada de ferro (cabo de ferro)", "icone": "res://arte/itens/espada_ferro.png", "pilha": 1, "dura": 312, "arma": {"dano": 22.0, "recarga": 0.9, "alcance": 2.7, "golpe": "diagonal"},
		"modelo": "res://modelos/itens/espada_ferro.glb", "na_mao": {"giro": Vector3(-30, 0, 0), "escala": 0.8}},
	# --- Co 0.26.0: lavoura ---
	"enxada_madeira": {"nome": "Enxada de madeira", "icone": "res://arte/itens/enxada_madeira.png", "pilha": 1, "duas_maos": true, "dura": 56, "ara": true,
		"arma": {"dano": 4.0, "recarga": 0.6, "alcance": 3.2, "golpe": "cavada"},
		"modelo": "res://modelos/itens/enxada_madeira.glb", "na_mao": {"escala": 0.85, "entre_maos": 0.16}},
	"enxada_pedra": {"nome": "Enxada de pedra", "icone": "res://arte/itens/enxada_pedra.png", "pilha": 1, "duas_maos": true, "dura": 88, "ara": true,
		"arma": {"dano": 6.0, "recarga": 0.55, "alcance": 3.2, "golpe": "cavada"},
		"modelo": "res://modelos/itens/enxada_pedra.glb", "na_mao": {"escala": 0.85, "entre_maos": 0.16}},
	"enxada_ferro": {"nome": "Enxada de ferro (cabo de madeira)", "icone": "res://arte/itens/enxada_ferro.png", "pilha": 1, "duas_maos": true, "dura": 184, "ara": true,
		"arma": {"dano": 8.0, "recarga": 0.5, "alcance": 3.2, "golpe": "cavada"},
		"modelo": "res://modelos/itens/enxada_ferro.glb", "na_mao": {"escala": 0.85, "entre_maos": 0.16}},
	"enxada_ferro_cf": {"nome": "Enxada de ferro (cabo de ferro)", "icone": "res://arte/itens/enxada_ferro.png", "pilha": 1, "duas_maos": true, "dura": 312, "ara": true,
		"arma": {"dano": 8.0, "recarga": 0.5, "alcance": 3.2, "golpe": "cavada"},
		"modelo": "res://modelos/itens/enxada_ferro.glb", "na_mao": {"escala": 0.85, "entre_maos": 0.16}},
	"semente_milho": {"nome": "Semente de milho", "icone": "res://arte/itens/semente_milho.png", "de_onde": "Às vezes cai das graminhas cortadas; a colheita devolve 2.", "pilha": 40, "constroi": "milho",
		"modelo": "res://modelos/itens/semente_milho.glb", "na_mao": {"giro": Vector3(0, 0, 0)}},
	"semente_trigo": {"nome": "Semente de trigo", "icone": "res://arte/itens/semente_trigo.png", "de_onde": "Às vezes cai das graminhas cortadas; a colheita devolve 2.", "pilha": 40, "constroi": "trigo",
		"modelo": "res://modelos/itens/semente_trigo.glb", "na_mao": {"giro": Vector3(0, 0, 0)}},
	"semente_abobora": {"nome": "Semente de abóbora", "icone": "res://arte/itens/semente_abobora.png", "de_onde": "Às vezes cai das graminhas cortadas; a colheita devolve 2.", "pilha": 40, "constroi": "abobora",
		"modelo": "res://modelos/itens/semente_abobora.glb", "na_mao": {"giro": Vector3(0, 0, 0)}},
	"semente_melancia": {"nome": "Semente de melancia", "icone": "res://arte/itens/semente_melancia.png", "de_onde": "Às vezes cai das graminhas cortadas; a colheita devolve 2.", "pilha": 40, "constroi": "melancia",
		"modelo": "res://modelos/itens/semente_melancia.glb", "na_mao": {"giro": Vector3(0, 0, 0)}},
	"milho": {"nome": "Milho", "icone": "res://arte/itens/milho.png", "de_onde": "Colhendo o milho maduro (1 a 2).", "pilha": 40, "cura": 5.0, "assa": {"vira": "milho_assado", "tempo": 30.0},
		"modelo": "res://modelos/itens/milho.glb", "na_mao": {"giro": Vector3(-20, 0, 10)}},
	"milho_assado": {"nome": "Milho assado", "icone": "res://arte/itens/milho_assado.png", "de_onde": "Assando milho na fogueira ou na fornalha.", "pilha": 40, "cura": 12.0,
		"modelo": "res://modelos/itens/milho_assado.glb", "na_mao": {"giro": Vector3(-20, 0, 10)}},
	"trigo": {"nome": "Trigo", "icone": "res://arte/itens/trigo.png", "de_onde": "Colhendo o trigo maduro.", "pilha": 40, 
		"modelo": "res://modelos/itens/trigo.glb", "na_mao": {"giro": Vector3(-20, 0, 10)}},
	"pao_cru": {"nome": "Pão cru", "icone": "res://arte/itens/pao_cru.png", "pilha": 40, "assa": {"vira": "pao", "tempo": 45.0},
		"modelo": "res://modelos/itens/pao_cru.glb", "na_mao": {"giro": Vector3(-20, 0, 10)}},
	"pao": {"nome": "Pão", "icone": "res://arte/itens/pao.png", "de_onde": "Assando pão cru na fogueira ou na fornalha.", "pilha": 40, "cura": 35.0,
		"modelo": "res://modelos/itens/pao.glb", "na_mao": {"giro": Vector3(-20, 0, 10)}},
	"abobora": {"nome": "Abóbora", "icone": "res://arte/itens/abobora.png", "de_onde": "A rama madura de abóbora solta abóboras do lado.", "pilha": 40, "cura": 6.0, "assa": {"vira": "abobora_assada", "tempo": 50.0},
		"modelo": "res://modelos/itens/abobora.glb", "na_mao": {"giro": Vector3(-20, 0, 10)}},
	"abobora_assada": {"nome": "Abóbora assada", "icone": "res://arte/itens/abobora_assada.png", "de_onde": "Assando abóbora na fogueira ou na fornalha.", "pilha": 40, "cura": 16.0,
		"modelo": "res://modelos/itens/abobora_assada.glb", "na_mao": {"giro": Vector3(-20, 0, 10)}},
	"melancia": {"nome": "Melancia", "icone": "res://arte/itens/melancia.png", "de_onde": "A rama madura de melancia solta melancias do lado.", "pilha": 40, "cura": 10.0,
		"modelo": "res://modelos/itens/melancia.glb", "na_mao": {"giro": Vector3(-20, 0, 10)}},
}

## Jeito de segurar quando o item não diz o seu.
const NA_MAO := {"giro": Vector3(-20, 0, 0)}

const TEMPO_NO_CHAO := 300.0  ## segundos até um item largado sumir (5 minutos)

static var _icones := {}


static func dados(id: String) -> Dictionary:
	return DADOS.get(id, {})


## Durabilidade do item novo (0 = não gasta).
static func dura(id: String) -> int:
	return int(dados(id).get("dura", 0))


static func icone(id: String) -> Texture2D:
	if not _icones.has(id):
		_icones[id] = load(DADOS[id]["icone"])
	return _icones[id]


static func jeito_na_mao(id: String) -> Dictionary:
	return dados(id).get("na_mao", NA_MAO)


## Modelo 3D do item.
static func modelo(id: String) -> String:
	return dados(id).get("modelo", "res://modelos/itens/pedra.glb")
