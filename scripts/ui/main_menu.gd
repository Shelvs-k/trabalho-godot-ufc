extends Control
@onready var anim = $AnimationPlayer
@onready var som_hover = $SomHover
@onready var som_clique = $SomClique
@onready var texto_creditos = $TelaCreditos/Conteudo/TextoCreditos
const ARQUIVO_CREDITOS = "res://creditos.txt"
var transicao_en_andamento: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	anim.play("intro")
	pass # Replace with function body.

func bloquear_botoes() -> void:
	transicao_en_andamento = true
	$"InterfaceMenu/Botões/Jogar".disabled = true
	$"InterfaceMenu/Botões/Sair".disabled = true

func _on_mouse_entered() -> void:
	if not transicao_en_andamento and not anim.is_playing():
		som_hover.play()

func _on_jogar_pressed() -> void:
	if transicao_en_andamento:
		return
	som_clique.play()
	bloquear_botoes()
	await som_clique.finished
	get_tree().change_scene_to_file("res://scenes/levels/fase_1.tscn")
	

func _on_sair_pressed() -> void:
	if transicao_en_andamento:
		return
	som_clique.play()
	bloquear_botoes()
	await som_clique.finished	
	get_tree().quit()
