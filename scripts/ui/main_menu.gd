extends Control
@onready var anim = $AnimationPlayer
@onready var som_hover = $SomHover
@onready var som_clique = $SomClique
@onready var texto_creditos = $TelaCreditos/Conteudo/TextoCreditos
const SETTINGS_SCENE := preload("res://scenes/ui/settings.tscn")
var transicao_en_andamento: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	anim.play("intro")
	pass # Replace with function body.

func bloquear_botoes() -> void:
	transicao_en_andamento = true
	$"InterfaceMenu/Botões/Jogar".disabled = true
	$"InterfaceMenu/Botões/Sair".disabled = true
	$"InterfaceMenu/Botões/Configurações".disabled = true

func desbloquear_botoes() -> void:
	transicao_en_andamento = false	
	$"InterfaceMenu/Botões/Jogar".disabled = false
	$"InterfaceMenu/Botões/Sair".disabled = false
	$"InterfaceMenu/Botões/Configurações".disabled = false

func apertar_botao() -> void:
	if transicao_en_andamento:
		return
	som_clique.play()
	bloquear_botoes()
	await som_clique.finished

func _on_mouse_entered() -> void:
	if not transicao_en_andamento and not anim.is_playing():
		som_hover.play()

func _on_jogar_pressed() -> void:
	await apertar_botao()
	get_tree().change_scene_to_file("res://scenes/levels/fase_1.tscn")

func _on_sair_pressed() -> void:
	await apertar_botao()
	get_tree().quit()

func abrir_configuracoes() -> void:
	var settings = SETTINGS_SCENE.instantiate()
	settings.config_fechada.connect(desbloquear_botoes)
	add_child(settings)

func _on_configurações_pressed() -> void:
	apertar_botao()
	abrir_configuracoes()
