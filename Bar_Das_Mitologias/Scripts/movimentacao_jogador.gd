extends CharacterBody3D

@export var velocidade: float = 7.0
@export var gravidade: float = 9.8
@export var multiplicador_corrida: float = 1.7   # velocidade ao segurar SHIFT (1.7 = 70% mais rápido)

@export var intervalo_passos: float = 0.45   # segundos entre um passo e outro

@onready var camera: Camera3D = $CameraJogador

var _tempo_passo: float = 0.0
var _correndo: bool = false

func _ready() -> void:
	# Garante que o rato começa capturado ao iniciar o jogo
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# O ESC agora abre o menu de pausa (menu_pausa.gd)

func _physics_process(delta: float) -> void:
	# Aplica a gravidade se não estiver no chão
	if not is_on_floor():
		velocity.y -= gravidade * delta

	# Lê as teclas WASD e as setas do teclado
# Lê as teclas WASD e as setas do teclado (com os valores corrigidos)
	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"):
		input_dir.y = 1   # Alterado para 1 (avança)
	if Input.is_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"):
		input_dir.y = -1  # Alterado para -1 (recua)
	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
		input_dir.x += 1

	# Pega a direção para onde a câmara está apontada (ignorando o eixo Y para não voar)
	var forward = -camera.global_transform.basis.z
	var right = camera.global_transform.basis.x
	forward.y = 0
	right.y = 0
	forward = forward.normalized()
	right = right.normalized()

	# Calcula a direção final do movimento com base na visão da câmara
	var direcao := (forward * input_dir.y + right * input_dir.x).normalized()
	
	_correndo = Input.is_key_pressed(KEY_SHIFT) and direcao != Vector3.ZERO
	var vel: float = velocidade * (multiplicador_corrida if _correndo else 1.0)

	if direcao:
		velocity.x = direcao.x * vel
		velocity.z = direcao.z * vel
	else:
		velocity.x = move_toward(velocity.x, 0, velocidade)
		velocity.z = move_toward(velocity.z, 0, velocidade)

	move_and_slide()
	_passos(delta)

func _passos(delta: float) -> void:
	var andando: bool = is_on_floor() and Vector2(velocity.x, velocity.z).length() > 0.5
	if not andando:
		_tempo_passo = intervalo_passos * 0.5   # o 1º passo sai logo ao começar a andar
		return
	_tempo_passo -= delta
	if _tempo_passo <= 0.0:
		_tempo_passo = intervalo_passos / (multiplicador_corrida if _correndo else 1.0)   # passos mais rápidos correndo
		Som.sfx("passo", -6.0, 0.15)
