extends Node2D

@export var inimigo: PackedScene

@onready var visivel = $VisibleOnScreenNotifier2D

var inimigo_morto = false
var spawn_visivel = false
var inimigo_atual: Inimigo

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	visivel.screen_entered.connect(_entrou_na_tela)
	visivel.screen_exited.connect(_saiu_da_tela)

func _entrou_na_tela() -> void:
	if inimigo_atual == null:
		criar_inimigo()
	spawn_visivel = true

func _saiu_da_tela() -> void:
	spawn_visivel = false
	criar_inimigo()

func verificar_spawn() -> bool:
	return not spawn_visivel and (inimigo_atual == null or inimigo_morto)

func criar_inimigo() -> void:
	if verificar_spawn() == false:
		return
	var novo_inimigo = inimigo.instantiate() as Inimigo

	inimigo_atual = novo_inimigo
	inimigo_morto = false

	novo_inimigo.morreu.connect(_ao_inimigo_morrer)
	novo_inimigo.global_position = global_position
	get_parent().add_child(novo_inimigo)

func _ao_inimigo_morrer() -> void:
	inimigo_morto = true
	criar_inimigo()
