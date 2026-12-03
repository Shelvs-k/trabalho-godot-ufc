
extends Node2D
class_name SpellCard

signal concluida

@export_range(0.1, 10.0, 0.1) var duracao_execucao: float = 2.0
@export var zoom_spell: Vector2 = Vector2(1.15, 1.15)
@export var duracao_zoom: float = 0.8
@export var volume_silencio: float = -50.0
@export var duracao_silencio: float = 0.8

var reimu
var camera: Camera2D
var musica: AudioStreamPlayer
var sprite: AnimatedSprite2D

const SPELL_IMAGE: Texture2D = preload(
	"res://sprites/player/attacks/spell card/spell_image.png"
)

var camada_imagem: CanvasLayer
var imagem_spell: TextureRect

var zoom_original: Vector2
var volume_original: float

var sobreposicao: ColorRect
var z_index_original: int
var z_relativo_original: bool


func _ready() -> void:
	reimu = get_tree().get_first_node_in_group("player")

	camera = reimu.get_node("Camera2D")
	sprite = reimu.animReimu

	musica = get_tree().current_scene.get_node_or_null("AudioStreamPlayer")

	zoom_original = camera.zoom

	if musica:
		volume_original = musica.volume_db

	await _iniciar_preparacao()


func _iniciar_preparacao() -> void:
	# Aproxima a câmera e diminui a música.
	var tween_inicio := create_tween().set_parallel(true)

	tween_inicio.tween_property(
		camera,
		"zoom",
		zoom_original * zoom_spell,
		duracao_zoom
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if musica:
		tween_inicio.tween_property(
			musica,
			"volume_db",
			volume_silencio,
			duracao_silencio
		).set_trans(Tween.TRANS_SINE)

	# Espera a animação inicial terminar.
	await sprite.animation_finished

	if tween_inicio.is_running():
		await tween_inicio.finished


	# Inicia a apresentação.
	sprite.play("spell_l")
	$SomAtivacao.play()

	_criar_sobreposicao()
	_exibir_imagem_spell()

	# Começa o escurecimento e a restauração da música imediatamente.
	var tween_apresentacao := create_tween().set_parallel(true)

	tween_apresentacao.tween_property(
		sobreposicao,
		"color",
		Color(0, 0, 0, 0.8),
		0.4
	).set_trans(Tween.TRANS_SINE)

	if musica:
		tween_apresentacao.tween_property(
			musica,
			"volume_db",
			volume_original,
			0.6
		).set_trans(Tween.TRANS_SINE)

	# Espera o som terminar antes de desativar o loop.
	await $SomAtivacao.finished

	sprite.sprite_frames.set_animation_loop("spell_l", false)

	# Espera a animação atual terminar.
	await sprite.animation_finished

	# Garante que todas as transições tenham terminado.
	if tween_apresentacao.is_running():
		await tween_apresentacao.finished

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
	imagem_spell.modulate = Color(1, 1, 1, 0.45)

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

	var tween := create_tween()

	tween.tween_property(
		imagem_spell,
		"position",
		posicao_final,
		0.7
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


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
	# Reimu começa a animação final.
	sprite.sprite_frames.set_animation_loop("spell_e", false)
	sprite.play("spell_e")

	# A magia elimina os inimigos.
	_aplicar_dano_spell()

	# Restaura câmera, iluminação e imagem simultaneamente.
	var tween_final := create_tween().set_parallel(true)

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

	# Espera a animação e as transições terminarem.
	await sprite.animation_finished

	# Reimu já retorna ao idle enquanto a câmera está voltando.
	reimu.estadoAnimacao = reimu.EstadoAnim.IDLE
	sprite.play("idle")

	if tween_final.is_running():
		await tween_final.finished

	# Restaura a ordem de desenho original da Reimu.
	sprite.z_index = z_index_original
	sprite.z_as_relative = z_relativo_original

	# Remove os elementos visuais da apresentação.
	camada_imagem.queue_free()
	sobreposicao.queue_free()

	# Libera o jogador.
	concluida.emit()
	queue_free()
