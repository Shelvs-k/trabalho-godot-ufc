extends Control

@onready var botao_continuar = $Conteudo/Botoes/Continuar
@onready var botao_configuracoes = $Conteudo/Botoes/Configuracoes
@onready var botao_menu_principal = $Conteudo/Botoes/MenuPrincipal

const SETTINGS_SCENE = preload("res://scenes/ui/settings.tscn")
const SETTING_IMAGE = preload("res://images/Start Menu/main-menu.png")

var imagem

func _ready() -> void:
	botao_continuar.botao_pressionado.connect(continuar)
	botao_continuar.pressed.connect(bloquear_botoes)
	botao_configuracoes.botao_pressionado.connect(abrir_configuracoes)
	botao_configuracoes.pressed.connect(bloquear_botoes)
	botao_menu_principal.botao_pressionado.connect(voltar_menu_principal)
	botao_menu_principal.pressed.connect(bloquear_botoes)
	visible = false

func abrir() -> void:
	visible = true
	get_tree().paused = true

func bloquear_botoes() -> void:
	botao_configuracoes.disabled = true
	botao_continuar.disabled = true
	botao_menu_principal.disabled = true

func desbloquear_botoes() -> void:
	botao_configuracoes.disabled = false
	botao_continuar.disabled = false
	botao_menu_principal.disabled = false

func continuar() -> void:
	get_tree().paused = false
	visible = false
	desbloquear_botoes()

func abrir_configuracoes() -> void:
	imagem = TextureRect.new()
	imagem.texture = SETTING_IMAGE
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.size = get_viewport_rect().size
	imagem.modulate.a = 0.0
	add_child(imagem)
	var tween = create_tween()
	tween.tween_property(imagem, "modulate:a", 1.0, 0.6)
	await  tween.finished
	var configuracoes = SETTINGS_SCENE.instantiate()
	configuracoes.config_fechada.connect(fechar_configuracoes)
	add_child(configuracoes)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		if get_tree().paused:
			continuar()
		else:
			abrir()
		get_viewport().set_input_as_handled()

func fechar_configuracoes() -> void:
	var tween = create_tween()
	tween.tween_property(imagem, "modulate:a", 0.0, 0.6)
	await tween.finished
	imagem.queue_free()
	desbloquear_botoes()

func voltar_menu_principal() -> void:
	Transition.trocar_cena("res://scenes/ui/main_menu.tscn")
