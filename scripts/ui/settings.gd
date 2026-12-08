
extends Control

@onready var anim: AnimationPlayer = $AnimationPlayer

@onready var volume_master: HSlider = $"Volume/Volume Master/HSlider"
@onready var volume_music: HSlider = $"Volume/Volume BGM/HSlider"
@onready var volume_sfx: HSlider = $"Volume/Volume SFX/HSlider"

@onready var botao_controles: Button = $Botões/Controles
@onready var botao_voltar: Button = $"Botões/Voltar"

var fechando: bool = false
const CONTROLS_SCENE := preload("res://scenes/ui/controls.tscn")

signal config_fechada


func _ready() -> void:
	$Volume.visible = false
	botao_voltar.visible = false
	botao_voltar.disabled = true
	botao_controles.visible = false
	botao_controles.disabled = true
	botao_controles.botao_pressionado.connect(abrir_controles)
	botao_controles.pressed.connect(bloquear_botoes)
	carregar_volumes()

	volume_master.value_changed.connect(
		func(valor): alterar_volume("Master", valor)
	)
	
	volume_music.value_changed.connect(
		func(valor): alterar_volume("Music", valor)
	)

	volume_sfx.value_changed.connect(
		func(valor): alterar_volume("SFX", valor)
	)

	botao_voltar.botao_pressionado.connect(voltar_menu)
	botao_voltar.pressed.connect(bloquear_botoes)

	anim.play("abrir")
	await anim.animation_finished
	$Volume.visible = true
	botao_voltar.visible = true
	botao_voltar.disabled = false
	botao_controles.visible = true
	botao_controles.disabled = false

func carregar_volumes() -> void:
	volume_master.value = obter_volume("Master")
	volume_music.value = obter_volume("Music")
	volume_sfx.value = obter_volume("SFX")

func bloquear_botoes() -> void:
	$"Botões/Voltar".disabled = true
	$"Botões/Controles".disabled = true

func desbloquear_botoes() -> void:
	$"Botões/Voltar".disabled = false
	$"Botões/Controles".disabled = false

func obter_volume(nome_bus: String) -> float:
	var indice = AudioServer.get_bus_index(nome_bus)

	if indice == -1:
		push_error("Barramento não encontrado: " + nome_bus)
		return 100.0

	return AudioServer.get_bus_volume_linear(indice) * 100.0


func alterar_volume(nome_bus: String, valor: float) -> void:
	var indice = AudioServer.get_bus_index(nome_bus)

	if indice == -1:
		push_error("Barramento não encontrado: " + nome_bus)
		return

	AudioServer.set_bus_volume_linear(indice, valor / 100.0)

func abrir_controles() -> void:
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property($Volume, "modulate:a", 0, 1)
	tween.tween_property($"Botões", "modulate:a", 0, 1)
	await tween.finished
	var controles = CONTROLS_SCENE.instantiate()
	controles.controles_fechados.connect(fechar_controles)
	add_child(controles)

func fechar_controles() -> void:
	desbloquear_botoes()
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property($Volume, "modulate:a", 1, 1)
	tween.tween_property($"Botões", "modulate:a", 1, 1)

func voltar_menu() -> void:
	if fechando:
		return

	fechando = true
	$Volume.visible = false
	botao_voltar.visible = false
	botao_voltar.disabled = true
	botao_controles.visible = false
	botao_controles.disabled = true
	anim.play("fechar")
	await anim.animation_finished
	GameManager.salvar_configuracoes()
	config_fechada.emit()
	queue_free()
