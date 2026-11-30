extends Node

const VIDAS_INICIAIS: int = 2
const PONTOS_POR_VIDA: int = 10000

var pontuacao: int = 0
var vidas: int = VIDAS_INICIAIS
var proxima_vida_extra: int = PONTOS_POR_VIDA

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
