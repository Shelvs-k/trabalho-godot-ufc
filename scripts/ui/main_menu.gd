extends Control
@onready var anim = $AnimationPlayer
@onready var som_hover = $SomHover
@onready var som_clique = $SomClique
@onready var texto_creditos = $TelaCreditos/Conteudo/TextoCreditos
const ARQUIVO_CREDITOS = "res://creditos.txt"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	anim.play("intro")
	pass # Replace with function body.

func _on_mouse_entered() -> void:
	if not $"InterfaceMenu/Botões/Jogar".disabled and not $"InterfaceMenu/Botões/Sair".disabled:
		som_hover.play()

func _on_jogar_pressed() -> void:
	som_clique.play()
	await som_clique.finished
	get_tree().change_scene_to_file("res://scenes/levels/fase_1.tscn")

func _on_sair_pressed() -> void:
	som_clique.play()
	await som_clique.finished
	get_tree().quit()
