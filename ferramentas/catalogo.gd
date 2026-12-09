extends Node
## Gera o catálogo de bichos e itens a partir do código do jogo, para ele
## estar sempre igual ao jogo. Escreve docs/CATALOGO.md e o põe também na
## página do projeto (README.md, entre as marcas do catálogo).
## Roda sozinho no ferramentas/publicar.sh:
##   godot --headless --path . res://ferramentas/catalogo.tscn
## (como cena, e não com --script, para os autoloads, como Sons, existirem)

const MARCA_INICIO := "<!-- catalogo: gerado por ferramentas/catalogo.gd, não editar à mão -->"
const MARCA_FIM := "<!-- fim do catalogo -->"


func _ready() -> void:
	var versao := str(ProjectSettings.get_setting("application/config/version"))
	var linhas: PackedStringArray = []
	linhas.append("## Catálogo do jogo (versão %s)" % versao)
	linhas.append("")
	linhas.append("Gerado sozinho a partir do código a cada versão publicada.")
	linhas.append("")
	linhas.append("### Bichos")
	linhas.append("")
	for ficha: Dictionary in [Esqueleto.ficha(), Aranha.ficha(), JavaliMacho.ficha(), Porco.ficha(), Leitao.ficha(), Boi.ficha(), Vaca.ficha(), Bezerro.ficha(), Galo.ficha(), Galinha.ficha(), Pintinho.ficha(), Troll.ficha(), Coelhano.ficha()]:
		_bicho(linhas, ficha)
	linhas.append("### Itens")
	linhas.append("")
	for id: String in Itens.DADOS:
		_item(linhas, id)
	var texto := "\n".join(linhas) + "\n"
	# em docs/ as imagens ficam uma pasta acima
	_gravar("res://docs/CATALOGO.md", "# New Begins: bichos e itens\n\n" + texto.replace("src=\"", "src=\"../"))
	var leia := FileAccess.get_file_as_string("res://README.md")
	var i := leia.find(MARCA_INICIO)
	var j := leia.find(MARCA_FIM)
	if i >= 0 and j > i:
		leia = leia.substr(0, i + MARCA_INICIO.length()) + "\n\n" + texto + "\n" + leia.substr(j)
		_gravar("res://README.md", leia)
	print("Catálogo da versão %s gerado." % versao)
	get_tree().quit()


func _gravar(caminho: String, texto: String) -> void:
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	f.store_string(texto)
	f.close()


## Caminho para o Markdown (o README fica na raiz; o CATALOGO em docs/).
func _arquivo(res: String) -> String:
	return res.replace("res://", "")


func _bicho(linhas: PackedStringArray, f: Dictionary) -> void:
	var cor := "🔴 agressivo" if f["tipo"] == "agressivo" else "🟢 manso"
	linhas.append("#### %s (%s)" % [f["nome"], cor])
	linhas.append("")
	if FileAccess.file_exists("res://" + f["imagem"]):
		linhas.append("<img src=\"%s\" width=\"160\" alt=\"%s\">" % [f["imagem"], f["nome"]])
		linhas.append("")
	linhas.append(f["comportamento"])
	linhas.append("")
	linhas.append("- **Onde nasce:** " + f["onde"])
	linhas.append("- **Deixa ao morrer:** " + f["deixa"])
	linhas.append("")
	linhas.append("| Dado | Valor |")
	linhas.append("| --- | --- |")
	for d: Array in f["dados"]:
		linhas.append("| %s | %s |" % [d[0], _num(d[1])])
	linhas.append("")


func _item(linhas: PackedStringArray, id: String) -> void:
	var d := Itens.dados(id)
	linhas.append("#### %s" % d["nome"])
	linhas.append("")
	linhas.append("<img src=\"%s\" width=\"64\" alt=\"%s\">" % [_arquivo(d["icone"]), d["nome"]])
	linhas.append("")
	var dados: PackedStringArray = []
	dados.append("Empilha até %d" % int(d.get("pilha", 1)))
	if d.get("duas_maos", false):
		dados.append("usa as duas mãos")
	if float(d.get("cura", 0.0)) > 0.0:
		dados.append("comer cura %s de vida" % _num(d["cura"]))
	if d.has("constroi"):
		dados.append("segurando e clicando no chão, constrói (botão direito nela abre a criação de 4 espaços)")
	linhas.append("- " + "; ".join(dados) + ".")
	if d.has("arma"):
		var a: Dictionary = d["arma"]
		var golpe := "fura para a frente" if a.get("golpe", "") == "estocada" else "corta em diagonal"
		var arma := "- **Arma:** dano %s, um golpe a cada %s s, alcance %s m, %s" % [_num(a["dano"]), _num(a["recarga"]), _num(a["alcance"]), golpe]
		if a.has("bonus_madeira"):
			arma += ", +%d%% em árvores e madeira" % roundi((float(a["bonus_madeira"]) - 1.0) * 100.0)
		linhas.append(arma + ".")
	if d.has("arco"):
		linhas.append("- **Arco:** dano %s, mais o da flecha, vezes a puxada (segure o botão e solte; entre 70 e 80%% da barra o dano vai a 1,5x)." % _num(d["arco"]["dano"]))
	if d.has("flecha"):
		linhas.append("- **Flecha:** dano %s; atirada com o arco." % _num(d["flecha"]["dano"]))
	if d.has("armadura"):
		linhas.append("- **Armadura:** +%s de vida, %d%% de resistência." % [_num(d["armadura"]["vida"]), roundi(float(d["armadura"]["resistencia"]) * 100.0)])
	if d.has("dura"):
		linhas.append("- **Durabilidade:** %d golpes." % int(d["dura"]))
	if d.has("de_onde"):
		linhas.append("- **Onde achar:** " + d["de_onde"])
	for r: Dictionary in Receitas.todas_as_receitas():
		if r["sai"]["id"] == id:
			linhas.append("- **Criação:** %s → %d %s%s." % [_ingredientes(r["entra"]), int(r["sai"].get("quantidade", 1)), d["nome"], (" (só na bancada de pedra)" if r.get("precisa_bancada", false) is String else (" (só na bancada)" if r.get("precisa_bancada", false) else ""))])
	var usos: PackedStringArray = []
	for r: Dictionary in Receitas.todas_as_receitas():
		if (r["entra"] as Dictionary).has(id):
			usos.append(Itens.dados(r["sai"]["id"])["nome"])
	if not usos.is_empty():
		linhas.append("- **Serve para criar:** " + ", ".join(usos) + ".")
	linhas.append("")


func _ingredientes(entra: Dictionary) -> String:
	var partes: PackedStringArray = []
	for id: String in entra:
		partes.append("%d %s" % [int(entra[id]), Itens.dados(id)["nome"]])
	return " + ".join(partes)


func _num(v: Variant) -> String:
	if v is float and is_equal_approx(v, roundf(v)):
		return str(int(v))
	return str(v).replace(".0 ", " ").replace(".", ",")
