extends Control

const CENA_PRINCIPAL: String = "res://scenes/levels/fase_1.tscn"

@onready var botao_continuar: Button = $Botoes/Continuar
@onready var botao_novo_jogo: Button = $Botoes/NovoJogo


func _ready() -> void:
	botao_continuar.pressed.connect(_continuar)
	botao_novo_jogo.pressed.connect(_novo_jogo)


func _continuar() -> void:
	GameManager.preparar_continuacao()
	get_tree().change_scene_to_file(CENA_PRINCIPAL)


func _novo_jogo() -> void:
	GameManager.reiniciar_jogo()
	get_tree().change_scene_to_file(CENA_PRINCIPAL)
