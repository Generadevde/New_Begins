class_name FonteDeLuz
extends OmniLight3D
## Uma luz no mundo (tocha, fogueira, lanterna...). Ilumina de verdade o que
## está em volta e também conta na luz que o jogo "sente" (Iluminacao): perto
## dela é claro, então esqueleto não nasce e o que chegar perto desmonta.
## A chama treme um pouco.

const GRUPO := "fonte_de_luz"

var raio := 9.0  ## metros até onde ela alcança
var forca := 1.0  ## 1 = clara como o dia bem do lado dela

## Fincada (tocha no chão): a luz no chão em voxel vem do Subsolo (espalha
## de bloco em bloco, sem pesar). A luz do motor fica pequena e só para as
## coisas perto (bichos, construções), sem tocar no chão.
var no_chao := false
const CAMADA_DO_CHAO := 2  ## camada de desenho do chão em voxel (a luz do motor não pega)

var _base := 1.0
var _tempo := 0.0


func preparar(o_raio: float, a_forca: float, cor := Color("ffa04a")) -> void:
	raio = o_raio
	forca = a_forca
	omni_range = raio
	omni_attenuation = 1.4
	light_color = cor
	_base = 2.2 * forca
	light_energy = _base
	shadow_enabled = false  # Iluminacao liga a sombra só nas mais perto
	_tempo = randf() * 10.0


func _ready() -> void:
	add_to_group(GRUPO)


## Liga o modo fincado (ver `no_chao`).
func gravar_no_chao() -> void:
	no_chao = true
	omni_range = minf(raio * 0.4, 6.0)
	light_cull_mask = 0xFFFFF & ~CAMADA_DO_CHAO
	_registrar.call_deferred()


func _registrar() -> void:
	var subsolo := get_tree().get_first_node_in_group("subsolo")
	if subsolo != null and is_inside_tree():
		subsolo.por_luz(self)


func _exit_tree() -> void:
	if no_chao:
		var subsolo := get_tree().get_first_node_in_group("subsolo")
		if subsolo != null:
			subsolo.tirar_luz(self)


func _process(delta: float) -> void:
	_tempo += delta
	var tremor := sin(_tempo * 11.0) * 0.06 + sin(_tempo * 23.0 + 1.3) * 0.04 + sin(_tempo * 3.1) * 0.05
	light_energy = _base * (1.0 + tremor)
