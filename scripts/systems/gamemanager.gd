extends Node

const VIDAS_INICIAIS: int = 2
const PONTOS_POR_VIDA: int = 10000

var pontuacao: int = 0
var vidas: int = VIDAS_INICIAIS
var proxima_vida_extra: int = PONTOS_POR_VIDA
var ultimo_checkpoint: Vector2
var checkpoint_ativado: bool = false
var ponto_inicial: Vector2
var ponto_inicial_registrado: bool = false

signal vida_perdida
signal game_over

func adicionar_pontos(pontos: int) -> void:
	if pontos < 0:
		return
	pontuacao += pontos
	while pontuacao >= proxima_vida_extra:
		proxima_vida_extra += PONTOS_POR_VIDA
		vidas += 1

func perder_vida() -> void:
	if vidas <= 0:
		return
	vidas -= 1
	if vidas == 0:
		game_over.emit()
	else:
		vida_perdida.emit()

func registrar_checkpoint(posicao: Vector2) -> void:
	ultimo_checkpoint = posicao
	checkpoint_ativado = true

func registrar_ponto_inicial(posicao: Vector2) -> void:
	ponto_inicial = posicao
	ponto_inicial_registrado = true

func obter_ponto_respawn() -> Vector2:
	if checkpoint_ativado:
		return ultimo_checkpoint
	return ponto_inicial
