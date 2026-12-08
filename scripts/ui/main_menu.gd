extends Control
@onready var anim = $AnimationPlayer
@onready var texto_creditos = $TelaCreditos/Conteudo/TextoCreditos
const SETTINGS_SCENE := preload("res://scenes/ui/settings.tscn")
var transicao_en_andamento: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	anim.play("intro")
	bloquear_botoes()
	$"InterfaceMenu/Botões".modulate.a = 0.0
	$"InterfaceMenu/Botões/Sair".botao_pressionado.connect(_on_sair_pressed)
	$"InterfaceMenu/Botões/Sair".pressed.connect(apertar_botao)
	$"InterfaceMenu/Botões/Jogar".botao_pressionado.connect(_on_jogar_pressed)
	$"InterfaceMenu/Botões/Jogar".pressed.connect(apertar_botao)
	$"InterfaceMenu/Botões/Configurações".botao_pressionado.connect(_on_configurações_pressed)
	$"InterfaceMenu/Botões/Configurações".pressed.connect(apertar_botao)
	await anim.animation_finished
	desbloquear_botoes()

func bloquear_botoes() -> void:
	transicao_en_andamento = true
	$"InterfaceMenu/Botões/Jogar".disabled = true
	$"InterfaceMenu/Botões/Sair".disabled = true
	$"InterfaceMenu/Botões/Configurações".disabled = true

func desbloquear_botoes() -> void:
	var botao_atual = get_viewport().gui_get_focus_owner()
	if botao_atual:
		botao_atual.release_focus()
	var tween = create_tween()
	tween.tween_property($"InterfaceMenu/Botões", "modulate:a", 1, 0.3)
	await tween.finished
	transicao_en_andamento = false
	$"InterfaceMenu/Botões/Jogar".disabled = false
	$"InterfaceMenu/Botões/Sair".disabled = false
	$"InterfaceMenu/Botões/Configurações".disabled = false

func apertar_botao() -> void:
	if transicao_en_andamento:
		return
	bloquear_botoes()

func _on_jogar_pressed() -> void:
	await Transition.trocar_cena("res://scenes/levels/fase_1.tscn")

func _on_sair_pressed() -> void:
	get_tree().quit()

func abrir_configuracoes() -> void:
	var settings = SETTINGS_SCENE.instantiate()
	settings.config_fechada.connect(desbloquear_botoes)
	add_child(settings)

func _on_configurações_pressed() -> void:
	abrir_configuracoes()
