extends Node2D

@export var quantidade: int = 100
@export var velocidade: float = 900.0
@export var tempo_espera: float = 0.2

var jogador: Node2D
var iniciou_movimento: bool = false
var tempo: float = 0.0


func _ready() -> void:
	jogador = get_tree().get_first_node_in_group("player")


func _process(delta: float) -> void:
	if not is_instance_valid(jogador):
		return

	if not iniciou_movimento:
		tempo += delta
		if tempo < tempo_espera:
			return
		iniciou_movimento = true

	global_position = global_position.move_toward(
		jogador.global_position,
		velocidade * delta
	)

	if global_position.distance_to(jogador.global_position) < 20.0:
		GameManager.adicionar_pontos(quantidade)
		queue_free()
