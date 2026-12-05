extends Node2D

@export var quantidade: int = 100
@export var velocidade_inicial: float = 600.0
@export var velocidade_maxima: float = 20000.0
@export var multiplicador_distancia: float = 4.0
@export var aceleracao: float = 3000.0
@export var tempo_espera: float = 0.2

var jogador: Node2D
var iniciou_movimento: bool = false
var tempo: float = 0.0
var velocidade_atual: float

func _ready() -> void:
	jogador = get_tree().get_first_node_in_group("player")
	velocidade_atual = velocidade_inicial

func _process(delta: float) -> void:
	if not is_instance_valid(jogador):
		return
	if not iniciou_movimento:
		tempo += delta
		if tempo < tempo_espera:
			return
		iniciou_movimento = true
	var distancia := global_position.distance_to(jogador.global_position)
	var velocidade_alvo := clampf(
		distancia * multiplicador_distancia,
		velocidade_inicial,
		velocidade_maxima
	)
	velocidade_atual = move_toward(
		velocidade_atual,
		velocidade_alvo,
		aceleracao * delta
	)
	global_position = global_position.move_toward(
		jogador.global_position,
		velocidade_atual * delta
	)
	if global_position.distance_to(jogador.global_position) < 20.0:
		GameManager.adicionar_pontos(quantidade)
		queue_free()
