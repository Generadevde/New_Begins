class_name Jogador
extends CharacterBody3D
## Jogador em primeira pessoa.
## WASD ou setas andam, Shift corre (gasta fôlego), Espaço pula, o mouse olha em volta.

const VEL_ANDAR := 4.0
const VEL_CORRER := 7.5
const PULO := 6.0
const GRAVIDADE := 18.0
const SENSIBILIDADE := 0.0025
const ALTURA_DOS_OLHOS := 1.62

var vida := 100.0
var vida_max := 100.0
var folego := 100.0
var folego_max := 100.0
var limite := 115.0  ## até onde o jogador pode ir, em metros do centro
var _camera: Camera3D
var _olhar := 0.0
var _passo := 0.0
var _cansado := false


func _ready() -> void:
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.35
	capsula.height = 1.75
	var colisao := CollisionShape3D.new()
	colisao.shape = capsula
	colisao.position.y = 0.875
	add_child(colisao)
	_camera = Camera3D.new()
	_camera.position.y = ALTURA_DOS_OLHOS
	_camera.fov = 75.0
	_camera.near = 0.1
	_camera.far = 600.0
	add_child(_camera)
	_camera.current = true
	floor_snap_length = 0.4


## Gira o olhar. Recebe o movimento do mouse em pixels.
func olhar(relativo: Vector2) -> void:
	rotate_y(-relativo.x * SENSIBILIDADE)
	_olhar = clampf(_olhar - relativo.y * SENSIBILIDADE, -1.4, 1.4)
	_camera.rotation.x = _olhar


func _physics_process(delta: float) -> void:
	var lado := _tecla(KEY_D, KEY_RIGHT) - _tecla(KEY_A, KEY_LEFT)
	var frente := _tecla(KEY_S, KEY_DOWN) - _tecla(KEY_W, KEY_UP)
	var direcao := (global_transform.basis * Vector3(lado, 0.0, frente))
	direcao.y = 0.0
	direcao = direcao.normalized()
	# correr gasta fôlego; sem fôlego, só volta a correr depois de recuperar um pouco
	if _cansado and folego > folego_max * 0.25:
		_cansado = false
	var correndo := Input.is_physical_key_pressed(KEY_SHIFT) and direcao != Vector3.ZERO and not _cansado
	if correndo:
		folego = maxf(folego - 20.0 * delta, 0.0)
		_cansado = folego <= 0.0
	else:
		folego = minf(folego + 14.0 * delta, folego_max)
	var velocidade := VEL_CORRER if correndo else VEL_ANDAR
	velocity.x = move_toward(velocity.x, direcao.x * velocidade, 40.0 * delta)
	velocity.z = move_toward(velocity.z, direcao.z * velocidade, 40.0 * delta)
	if is_on_floor():
		if Input.is_physical_key_pressed(KEY_SPACE):
			velocity.y = PULO
	else:
		velocity.y -= GRAVIDADE * delta
	move_and_slide()
	position.x = clampf(position.x, -limite, limite)
	position.z = clampf(position.z, -limite, limite)

	# balanço leve da cabeça ao andar
	var andando := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and andando > 0.5:
		_passo += delta * andando * 1.9
	_camera.position.y = ALTURA_DOS_OLHOS + sin(_passo) * 0.035 * minf(andando / VEL_ANDAR, 1.5)


## Quanto as mãos devem balançar agora: x de um lado para o outro, y para baixo.
## Vai de -1 a 1 andando e fica em zero parado.
func balanco() -> Vector2:
	var andando := minf(Vector2(velocity.x, velocity.z).length() / VEL_ANDAR, 1.5)
	if not is_on_floor():
		andando = 0.0
	return Vector2(cos(_passo * 0.5), absf(sin(_passo * 0.5))) * andando


func _tecla(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0
