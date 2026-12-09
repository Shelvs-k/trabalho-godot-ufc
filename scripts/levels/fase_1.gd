extends Node2D

# Configurações da arena
@export_group("Arena")
@export var posicao_barreira_esquerda_x: float = 52400.0
@export var centro_barreiras_y: float = 106.0
@export var tamanho_barreiras: Vector2 = Vector2(127, 1206.5)

@export_group("Câmera")
@export var zoom_batalha: Vector2 = Vector2(1.35, 1.35)
@export var duracao_transicao: float = 1.5
@export var zoom_morte_boss: Vector2 = Vector2(1.65, 1.65)

@export_group("Câmera lenta")
@export_range(0.05, 1.0) var escala_tempo_morte: float = 0.25
@export var duracao_entrada_camera_lenta: float = 0.5
@export var duracao_saida_camera_lenta: float = 1.3

@export_group("Música")
@export var volume_musica_normal: float = 0.0
@export var volume_musica_batalha: float = 0.0

const MUSICA_BATALHA: AudioStream = preload(
	"res://audio/BGM/Stage 1/Reverse Ideology.mp3"
)

const SOM_MORTE_BOSS: AudioStream = preload(
	"res://audio/SFX/boss-death-sfx.mp3"
)

@onready var reimu: CharacterBody2D = $Reimu
@onready var camera: Camera2D = $Reimu/Camera2D
@onready var miniboss: GiantSkeleton = $"Giant Skeleton"
@onready var musica_normal: AudioStreamPlayer = $AudioStreamPlayer
@onready var colisao_barreira_direita: CollisionShape2D = $"Parede Invisível2/CollisionShape2D"

var barreira_esquerda: StaticBody2D
var colisao_barreira_esquerda: CollisionShape2D

var musica_batalha: AudioStreamPlayer
var som_morte_boss: AudioStreamPlayer

var zoom_original: Vector2
var posicao_camera_original: Vector2
var posicao_camera_local_original: Vector2
var escala_tempo_original: float

var camada_barra_boss: CanvasLayer
var barra_vida_boss: ProgressBar

var batalha_ativa: bool = false
var batalha_encerrada: bool = false


func _ready() -> void:
	zoom_original = camera.zoom
	posicao_camera_original = camera.position
	escala_tempo_original = Engine.time_scale

	GameManager.reiniciar_jogo()
	_criar_barreira_esquerda()
	_criar_jogador_musica_batalha()
	_criar_som_morte_boss()
	_criar_interface_boss()

	# As barreiras ficam desativadas até o início da batalha.
	colisao_barreira_esquerda.disabled = true
	colisao_barreira_direita.disabled = true

	# A barra também começa escondida.
	camada_barra_boss.hide()

	miniboss.batalha_comecou.connect(_iniciar_batalha)
	miniboss.morreu.connect(_ao_miniboss_morrer)


func _exit_tree() -> void:
	# Evita deixar o jogo em câmera lenta se a cena for encerrada.
	Engine.time_scale = escala_tempo_original


func _process(_delta: float) -> void:
	if batalha_ativa and is_instance_valid(miniboss):
		if is_instance_valid(barra_vida_boss):
			barra_vida_boss.value = miniboss.vida


# Cria a barreira esquerda da arena.
func _criar_barreira_esquerda() -> void:
	barreira_esquerda = StaticBody2D.new()
	barreira_esquerda.name = "BarreiraEsquerda"
	barreira_esquerda.collision_layer = 1
	barreira_esquerda.collision_mask = 0

	var forma := RectangleShape2D.new()
	forma.size = tamanho_barreiras

	colisao_barreira_esquerda = CollisionShape2D.new()
	colisao_barreira_esquerda.shape = forma

	barreira_esquerda.add_child(colisao_barreira_esquerda)
	add_child(barreira_esquerda)

	barreira_esquerda.global_position = Vector2(
		posicao_barreira_esquerda_x,
		centro_barreiras_y
	)


# Prepara o segundo jogador de música.
func _criar_jogador_musica_batalha() -> void:
	musica_batalha = AudioStreamPlayer.new()
	musica_batalha.name = "MusicaBatalha"
	musica_batalha.stream = MUSICA_BATALHA
	musica_batalha.bus = "Music"

	add_child(musica_batalha)


# Prepara o efeito sonoro da morte do miniboss.
func _criar_som_morte_boss() -> void:
	som_morte_boss = AudioStreamPlayer.new()
	som_morte_boss.name = "SomMorteBoss"
	som_morte_boss.stream = SOM_MORTE_BOSS
	som_morte_boss.bus = "SFX"

	add_child(som_morte_boss)


# Cria a barra de vida do miniboss.
func _criar_interface_boss() -> void:
	camada_barra_boss = CanvasLayer.new()
	camada_barra_boss.name = "InterfaceMiniboss"
	camada_barra_boss.layer = 5

	add_child(camada_barra_boss)

	var titulo := Label.new()
	titulo.text = "ESQUELETO GIGANTE"
	titulo.position = Vector2(660, 25)
	titulo.size = Vector2(600, 30)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 24)

	camada_barra_boss.add_child(titulo)

	barra_vida_boss = ProgressBar.new()
	barra_vida_boss.position = Vector2(660, 60)
	barra_vida_boss.size = Vector2(600, 28)
	barra_vida_boss.min_value = 0
	barra_vida_boss.max_value = miniboss.vida_maxima
	barra_vida_boss.value = miniboss.vida
	barra_vida_boss.show_percentage = false

	camada_barra_boss.add_child(barra_vida_boss)


# Inicia a sequência da batalha.
func _iniciar_batalha() -> void:
	if batalha_ativa or batalha_encerrada:
		return

	batalha_ativa = true

	# Fecha a arena.
	colisao_barreira_esquerda.set_deferred("disabled", false)
	colisao_barreira_direita.set_deferred("disabled", false)

	# Mostra a barra de vida.
	barra_vida_boss.max_value = miniboss.vida_maxima
	barra_vida_boss.value = miniboss.vida
	camada_barra_boss.show()

	# Amplia a câmera gradualmente.
	var tween_camera := create_tween()
	tween_camera.tween_property(
		camera,
		"zoom",
		zoom_batalha,
		duracao_transicao
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_transicionar_para_musica_batalha()


# Faz o crossfade para a música do miniboss.
func _transicionar_para_musica_batalha() -> void:
	musica_batalha.volume_db = -40.0
	musica_batalha.play()

	var tween := create_tween().set_parallel(true)

	tween.tween_property(
		musica_normal,
		"volume_db",
		-40.0,
		duracao_transicao
	)

	tween.tween_property(
		musica_batalha,
		"volume_db",
		volume_musica_batalha,
		duracao_transicao
	)

	await tween.finished
	musica_normal.stop()


# Recebe o sinal de morte do miniboss.
func _ao_miniboss_morrer() -> void:
	if batalha_encerrada:
		return

	batalha_encerrada = true

	# Toca o efeito sonoro imediatamente.
	som_morte_boss.play()

	# Inicia o efeito cinematográfico.
	_iniciar_cinematica_morte()

	_finalizar_batalha()


# Aplica câmera lenta e aproxima a câmera do miniboss.
func _iniciar_cinematica_morte() -> void:
	# Guarda o deslocamento original da câmera em relação à Reimu.
	posicao_camera_local_original = camera.position
	# Desvincula a câmera da Reimu, preservando sua posição global.
	camera.reparent(get_tree().current_scene, true)
	var sprite_boss: AnimatedSprite2D = miniboss.get_node("Sprite")
	var alvo_camera := sprite_boss.global_position
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)

	# Desacelera o jogo inteiro.
	tween.tween_method(
		_definir_escala_tempo,
		Engine.time_scale,
		escala_tempo_morte,
		duracao_entrada_camera_lenta
	)

	# Centraliza a câmera no esqueleto.
	tween.tween_property(
		camera,
		"global_position",
		alvo_camera,
		duracao_entrada_camera_lenta
	)	

	# Aproxima um pouco mais o zoom.
	tween.tween_property(
		camera,
		"zoom",
		zoom_morte_boss,
		duracao_entrada_camera_lenta
	)


# Atualiza a escala global de tempo.
func _definir_escala_tempo(valor: float) -> void:
	Engine.time_scale = valor


# Espera a animação de morte antes de abrir a arena.
func _finalizar_batalha() -> void:
	await get_tree().create_timer(1.3).timeout

	# Restaura gradualmente a velocidade e a câmera.
	await _restaurar_cinematica_morte()

	batalha_ativa = false

	# Abre as barreiras.
	colisao_barreira_esquerda.set_deferred("disabled", true)
	colisao_barreira_direita.set_deferred("disabled", true)

	# Esconde a interface do miniboss.
	camada_barra_boss.hide()

	await Transition.trocar_cena("res://scenes/ui/credits.tscn")


# Retorna gradualmente à câmera e à velocidade normais.
func _restaurar_cinematica_morte() -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)

	tween.tween_method(
		_definir_escala_tempo,
		Engine.time_scale,
		escala_tempo_original,
		duracao_saida_camera_lenta
	)

	var posicao_retorno := reimu.global_position + posicao_camera_local_original
	tween.tween_property(
		camera,	
		"global_position",
		posicao_retorno,
		duracao_saida_camera_lenta
	)

	tween.tween_property(
		camera,
		"zoom",
		zoom_original,
		duracao_saida_camera_lenta
	)

	await tween.finished
	camera.reparent(reimu, false)
	camera.position = posicao_camera_local_original
	# Garante que não fique nenhuma diferença residual.
	Engine.time_scale = escala_tempo_original


# Retorna gradualmente à música da fase.
func _transicionar_para_musica_normal() -> void:
	musica_normal.volume_db = -40.0
	musica_normal.play()

	var tween := create_tween().set_parallel(true)

	tween.tween_property(
		musica_normal,
		"volume_db",
		volume_musica_normal,
		duracao_transicao
	)

	tween.tween_property(
		musica_batalha,
		"volume_db",
		-40.0,
		duracao_transicao
	)

	await tween.finished
	musica_batalha.stop()
