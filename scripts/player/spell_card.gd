extends Node2D
class_name SpellCard

signal concluida

@export_range(0.1, 10.0, 0.1) var duracao_execucao: float = 2.0
@export var zoom_spell: Vector2 = Vector2(1.15, 1.15)
@export var duracao_zoom: float = 0.8
@export var volume_silencio: float = -50.0
@export var duracao_silencio: float = 0.8

@export_group("Tremedeira da Spell Card")
@export var intensidade_tremor: float = 20.0
@export var duracao_tremor: float = 3.0

var tremor_ativo: bool = false
var tempo_tremor: float = 0.0
var offset_original: Vector2

var reimu
var camera: Camera2D
var musica: AudioStreamPlayer
var sprite: AnimatedSprite2D

const SPELL_IMAGE: Texture2D = preload(
	"res://sprites/player/attacks/spell card/spell_image.png"
)
const CENA_YIN_YANG = preload("res://scenes/player/spell card/yin_yang.tscn")
const CENA_CIRCULO_MAGICO = preload("res://scenes/player/spell card/circulo_magico.tscn")

const VELOCIDADE_MAX_EXTERNA := 0.6
const VELOCIDADE_MAX_INTERMEDIARIA := -0.9
const VELOCIDADE_MAX_CENTRAL := 1.2

const DURACAO_ACELERACAO := 2.0
const DURACAO_DESACELERACAO := 1.0

var titulo_spell: Label
var feixe_spell: ColorRect
var yin_yang: ColorRect
var material_yin_yang: ShaderMaterial
var circulo_magico: ColorRect
var material_circulo: ShaderMaterial
var material_explosao: ShaderMaterial
var velocidade_externa := 1.0
var velocidade_intermediaria := -3.0
var velocidade_central := 2.0

var angulo_externo := 0.0
var angulo_intermediario := 0.0
var angulo_central := 0.0

var camada_imagem: CanvasLayer
var imagem_spell: TextureRect
@onready var particulas: ColorRect = $CamadaVisual/Particulas
@onready var explosao: ColorRect = $CamadaVisual/AbsorcaoEnergia

var zoom_original: Vector2
var volume_original: float

var sobreposicao: ColorRect
var z_index_original: int
var z_relativo_original: bool

@onready var absorcao: ColorRect = $CamadaVisual/AbsorcaoEnergia

func _ready() -> void:
	reimu = get_tree().get_first_node_in_group("player")

	if reimu == null:
		push_error("Reimu não encontrada no grupo player!")
		return

	camera = reimu.get_node_or_null("Camera2D")

	if camera == null:
		push_error("Camera2D não encontrada dentro da Reimu!")
		return
	sprite = reimu.animReimu

	musica = get_tree().current_scene.get_node_or_null("AudioStreamPlayer")

	zoom_original = camera.zoom

	if musica:
		volume_original = musica.volume_db

	await _iniciar_preparacao()

func _configurar_explosao() -> void:
	explosao.material = explosao.material.duplicate()
	material_explosao = explosao.material as ShaderMaterial

	material_explosao.set_shader_parameter("progresso", 0.0)
	explosao.z_as_relative = false
	explosao.z_index = 4090

	explosao.modulate.a = 0.0
	explosao.visible = true


func _animar_explosao() -> void:
	explosao.modulate.a = 1.0

	var tween := create_tween()

	tween.tween_method(
		func(valor: float):
			material_explosao.set_shader_parameter(
				"progresso",
				valor
			),
		0.0,
		1.0,
		0.7
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		explosao,
		"modulate:a",
		0.0,
		0.15
	)

func _atualizar_centro_efeitos() -> void:
	$CamadaVisual.position = Vector2(
		-$CamadaVisual.size.x / 2.0,
		-$CamadaVisual.size.y / 2.0
	)

	var posicao_reimu_tela = reimu.get_global_transform_with_canvas().origin

	var posicao_local = (
		explosao.get_global_transform_with_canvas().affine_inverse()
		* posicao_reimu_tela
	)

	var centro_normalizado = posicao_local / explosao.size

	material_explosao.set_shader_parameter(
		"centro",
		centro_normalizado
	)

	particulas.material.set_shader_parameter(
		"centro",
		centro_normalizado
	)
func _process(delta: float) -> void:
	_atualizar_centro_efeitos()

	if material_circulo != null:
		angulo_externo += velocidade_externa * delta
		angulo_intermediario += velocidade_intermediaria * delta
		angulo_central += velocidade_central * delta

		material_circulo.set_shader_parameter(
			"rotation_externa",
			angulo_externo
		)

		material_circulo.set_shader_parameter(
			"rotation_intermediaria",
			angulo_intermediario
		)

		material_circulo.set_shader_parameter(
			"rotation",
			angulo_central
		)

	if not tremor_ativo:
		return

	tempo_tremor += delta

	var progresso := clampf(tempo_tremor / duracao_tremor, 0.0, 1.0)
	var intensidade_atual := intensidade_tremor * (1.0 - progresso)

	camera.offset = offset_original + Vector2(
		randf_range(-intensidade_atual, intensidade_atual),
		randf_range(-intensidade_atual, intensidade_atual)
	)

	if progresso >= 1.0:
		tremor_ativo = false
		camera.offset = offset_original

func _iniciar_preparacao() -> void:
	particulas.visible = false
	# Aproxima a câmera e diminui a música.
	var tween_inicio := create_tween().set_parallel(true)
	_criar_sobreposicao()
	_configurar_explosao()

	tween_inicio.tween_property(
		camera,
		"zoom",
		zoom_original * zoom_spell,
		duracao_zoom
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween_inicio.tween_property(
	sobreposicao,
	"color",
	Color(0, 0, 0, 0.8),
	0.8
).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	if musica:
		tween_inicio.tween_property(
			musica,
			"volume_db",
			volume_silencio,
			duracao_silencio
		).set_trans(Tween.TRANS_SINE)
	_criar_yin_yang()
	_animar_yin_yang()
	_criar_circulo_magico()
	material_circulo.set_shader_parameter("opacity", 0.0)

	var tween_circulo := create_tween().set_parallel(true)

	tween_circulo.tween_method(
		func(valor: float):
			material_circulo.set_shader_parameter("opacity", valor),
		0.0,
		0.7,
		DURACAO_ACELERACAO
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	_acelerar_circulo_magico()

	# Espera a animação inicial terminar.
	await sprite.animation_finished

	if tween_inicio.is_running():
		await tween_inicio.finished


	# Inicia a apresentação.
	sprite.play("spell_l")
	particulas.visible = true
	particulas.z_as_relative = false
	particulas.z_index = 4090
	particulas.modulate.a = 0.0

	var tween_particulas := create_tween()
	tween_particulas.tween_property(
		particulas,
		"modulate:a",
		1.0,
		0.8
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_criar_clarao()
	$SomAtivacao.play()
	_iniciar_tremor()
	_exibir_imagem_spell()

	# Garante que a animação continue em loop durante a cinemática.
	sprite.sprite_frames.set_animation_loop("spell_l", true)

	# Espera o som terminar.
	await $SomAtivacao.finished

	# Agora pode começar a finalização.
	await _finalizar_spell_card()



func _exibir_imagem_spell() -> void:
	camada_imagem = CanvasLayer.new()
	camada_imagem.layer = 5
	add_child(camada_imagem)

	imagem_spell = TextureRect.new()
	imagem_spell.texture = SPELL_IMAGE
	imagem_spell.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem_spell.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	var tamanho := SPELL_IMAGE.get_size()
	imagem_spell.size = tamanho * 1.1

	# Transparência inicial de 75%.
	imagem_spell.modulate = Color(1, 1, 1, 0.0)

	var tamanho_tela := get_viewport().get_visible_rect().size

	# Centro horizontal em 25% da largura da tela.
	var posicao_final := Vector2(
		tamanho_tela.x * 0.25 - tamanho.x / 2.0,
		tamanho_tela.y - tamanho.y * 1.155
	)

	# Começa fora da tela, à esquerda, na mesma altura.
	imagem_spell.position = Vector2(
		-tamanho.x,
		posicao_final.y
	)

	camada_imagem.add_child(imagem_spell)

	titulo_spell = Label.new()
	titulo_spell.text = 'Spirit Sign "Fantasy Seal"'

	titulo_spell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_spell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	titulo_spell.add_theme_font_size_override("font_size", 32)
	titulo_spell.add_theme_constant_override("outline_size", 9)

	titulo_spell.size = Vector2(650, 80)
	titulo_spell.position = Vector2(
		tamanho_tela.x * 0.25 + tamanho.x * 0.85,
		posicao_final.y + tamanho.y * 0.85
	)
	
	titulo_spell.modulate.a = 0.0

	var tween_titulo := create_tween()

	tween_titulo.tween_property(
		titulo_spell,
		"modulate:a",
		1.0,
		0.6
	)
	
	feixe_spell = ColorRect.new()
	feixe_spell.color = Color.WHITE
	feixe_spell.size = Vector2(0, 12)

	var material_feixe := ShaderMaterial.new()
	material_feixe.shader = load("res://shaders/player/feixe_spell.gdshader")
	feixe_spell.material = material_feixe
	var posicao_final_feixe := titulo_spell.position + Vector2(-25, 34)
	feixe_spell.position = posicao_final_feixe + Vector2(350, 0)

	camada_imagem.add_child(feixe_spell)

	var tween_feixe := create_tween()
	tween_feixe.set_parallel(true)

	tween_feixe.tween_property(
		feixe_spell,
		"size:x",
		700.0,
		0.5
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	tween_feixe.tween_property(
		feixe_spell,
		"position:x",
		posicao_final_feixe.x,
		0.5
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	camada_imagem.add_child(titulo_spell)

	var tween := create_tween().set_parallel(true)

	tween.tween_property(
		imagem_spell,
		"position",
		posicao_final,
		0.7
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	
	tween.tween_property(
		imagem_spell,
		"modulate:a",
		0.75,
		0.7
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func _criar_yin_yang() -> void:
	yin_yang = CENA_YIN_YANG.instantiate()
	yin_yang.size = Vector2(1920, 1080)
	reimu.get_parent().add_child(yin_yang)
	
	yin_yang.global_position = reimu.global_position
	yin_yang.position -= yin_yang.size / 2.0

	yin_yang.z_as_relative = false
	yin_yang.z_index = 4090

	sprite.z_as_relative = false
	sprite.z_index = 4091

	yin_yang.material = yin_yang.material.duplicate()
	material_yin_yang = yin_yang.material as ShaderMaterial

	material_yin_yang.set_shader_parameter("rect_size", yin_yang.size)
	material_yin_yang.set_shader_parameter("progress", 0.25)
	material_yin_yang.set_shader_parameter("opacity", 1.0)
	material_yin_yang.set_shader_parameter("rotation", 0.0)

func _criar_circulo_magico() -> void:
	circulo_magico = CENA_CIRCULO_MAGICO.instantiate()
	circulo_magico.size = Vector2(1100, 1100)
	reimu.get_parent().add_child(circulo_magico)

	circulo_magico.global_position = reimu.global_position
	circulo_magico.position -= circulo_magico.size / 2.0

	circulo_magico.z_as_relative = false
	circulo_magico.z_index = 4090

	circulo_magico.material = circulo_magico.material.duplicate()
	material_circulo = circulo_magico.material as ShaderMaterial

	material_circulo.set_shader_parameter(
		"rect_size",
		circulo_magico.size
	)
	material_circulo.set_shader_parameter("rotation", 0.0)
	material_circulo.set_shader_parameter("rotation_externa", 0.0)
	material_circulo.set_shader_parameter("rotation_intermediaria", 0.0)
	material_circulo.set_shader_parameter("opacity", 1.0)

func _animar_yin_yang() -> void:
	var tween := create_tween().set_parallel(true)

	tween.tween_method(
		func(valor: float):
			material_yin_yang.set_shader_parameter("progress", valor),
		0.0,
		0.25,
		1.2
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	tween.tween_method(
		func(valor: float):
			material_yin_yang.set_shader_parameter("opacity", valor),
		0.0,
		0.7,
		1.2
	)

func _acelerar_circulo_magico() -> void:
	var tween := create_tween().set_parallel(true)

	tween.tween_property(
		self,
		"velocidade_externa",
		VELOCIDADE_MAX_EXTERNA,
		DURACAO_ACELERACAO
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		self,
		"velocidade_intermediaria",
		VELOCIDADE_MAX_INTERMEDIARIA,
		DURACAO_ACELERACAO
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		self,
		"velocidade_central",
		VELOCIDADE_MAX_CENTRAL,
		DURACAO_ACELERACAO
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _desacelerar_circulo_magico() -> Tween:
	var tween := create_tween().set_parallel(true)

	tween.tween_property(
		self,
		"velocidade_externa",
		0.0,
		DURACAO_DESACELERACAO
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		self,
		"velocidade_intermediaria",
		0.0,
		DURACAO_DESACELERACAO
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		self,
		"velocidade_central",
		0.0,
		DURACAO_DESACELERACAO
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	var opacidade_atual: float = material_circulo.get_shader_parameter("opacity")

	tween.tween_method(
		func(valor: float):
			material_circulo.set_shader_parameter("opacity", valor),
		opacidade_atual,
		0.0,
		DURACAO_DESACELERACAO
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	return tween

func _criar_clarao() -> void:
	var clarao := ColorRect.new()
	clarao.color = Color.WHITE
	clarao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clarao.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clarao.z_as_relative = false
	clarao.z_index = 4093

	var camada := CanvasLayer.new()
	camada.layer = 10
	add_child(camada)
	camada.add_child(clarao)

	clarao.modulate.a = 0.0

	var tween := create_tween()
	tween.tween_property(clarao, "modulate:a", 0.85, 0.06)
	tween.tween_property(clarao, "modulate:a", 0.0, 0.35)

	await tween.finished
	camada.queue_free()

func _iniciar_tremor() -> void:
	offset_original = camera.offset
	tempo_tremor = 0.0
	tremor_ativo = true

func _criar_sobreposicao() -> void:
	sobreposicao = ColorRect.new()
	sobreposicao.color = Color(0, 0, 0, 0)
	sobreposicao.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Posiciona o retângulo para cobrir a câmera inteira.
	var tamanho_tela := camera.get_viewport_rect().size
	var tamanho_mundo := tamanho_tela / camera.zoom

	var centro_camera := camera.get_screen_center_position()
	var centro_local := camera.to_local(centro_camera)

	sobreposicao.size = tamanho_mundo * 1.5
	sobreposicao.position = centro_local - tamanho_mundo / 1.5

	# A sobreposição fica acima do cenário, mas abaixo da Reimu.
	sobreposicao.z_index = 4090
	sobreposicao.z_as_relative = false

	z_index_original = sprite.z_index
	z_relativo_original = sprite.z_as_relative

	sprite.z_index = 4091
	sprite.z_as_relative = false

	camera.add_child(sobreposicao)


func _aplicar_dano_spell() -> void:
	var causador = reimu

	GameManager.silenciar_som_pontuacao = true
	GameManager.silenciar_sons_inimigos = true

	for no in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(no):
			continue

		var inimigo := no as Inimigo

		if inimigo == null or inimigo.inimigo_morto:
			continue

		if inimigo.has_method("receber_dano_spell_card"):
			inimigo.receber_dano_spell_card(
				25,
				global_position,
				causador
			)
		else:
			inimigo.receber_dano(
				25,
				global_position,
				causador
			)

	GameManager.silenciar_som_pontuacao = false
	GameManager.silenciar_sons_inimigos = false


func _finalizar_spell_card() -> void:
	# Restaura câmera, iluminação e imagem simultaneamente.
	var tween_final := create_tween().set_parallel(true)
	
	tween_final.tween_property(
	particulas,
	"modulate:a",
	0.0,
	0.8
).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	tween_final.tween_property(
		camera,
		"zoom",
		zoom_original,
		0.8
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	tween_final.tween_property(
		sobreposicao,
		"color",
		Color(0, 0, 0, 0),
		0.6
	)

	tween_final.tween_property(
		imagem_spell,
		"modulate",
		Color(1, 1, 1, 0),
		0.6
	)
	
	tween_final.tween_property(
		titulo_spell,
		"modulate:a",
		0.0,
		0.5
	)
	
	tween_final.tween_property(
		feixe_spell,
		"modulate:a",
		0.0,
		0.5
	)
	
	if musica:
		tween_final.tween_property(
			musica,
			"volume_db",
			volume_original,
			0.8
		).set_trans(Tween.TRANS_SINE)
	# Espera toda a restauração visual terminar.
	await tween_final.finished

	# Agora Reimu pode voltar a sofrer gravidade.
	reimu.spell_card_gravidade_ativa = true

	# Inicia a animação final.
	reimu.estadoAnimacao = reimu.EstadoAnim.SPELL_E

	sprite.sprite_frames.set_animation_loop("spell_e", false)
	sprite.play("spell_e")
	yin_yang.desacelerando = true
	
	var tween_circulo := _desacelerar_circulo_magico()
	var tween_yin_yang := create_tween()

	var opacidade_atual: float = material_yin_yang.get_shader_parameter("opacity")

	tween_yin_yang.tween_method(
		func(valor: float):
			material_yin_yang.set_shader_parameter("opacity", valor),
		opacidade_atual,
		0.0,
		1.0
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	# A magia elimina os inimigos.
	$SomExplosao.play()
	_animar_explosao()
	_aplicar_dano_spell()

	# Espera a animação final terminar.
	await sprite.animation_finished
	# Libera o jogador somente depois que tudo desapareceu.
	concluida.emit()
	# Espera os efeitos mágicos desaparecerem completamente.
	await tween_yin_yang.finished
	await tween_circulo.finished
	# Restaura a ordem de desenho original da Reimu.
	sprite.z_index = z_index_original
	sprite.z_as_relative = z_relativo_original
	# Remove os elementos visuais da apresentação.
	camada_imagem.queue_free()
	sobreposicao.queue_free()
	circulo_magico.queue_free()
	yin_yang.queue_free()
	queue_free()
