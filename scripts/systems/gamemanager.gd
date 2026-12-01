extends Node

const SOM_PONTOS: AudioStream = preload("res://audio/SFX/itemcollect-sfx.mp3")
const SOM_VIDA_EXTRA: AudioStream = preload("res://audio/SFX/life-get-sfx.mp3")
const SOM_BOMBA: AudioStream = preload("res://audio/SFX/bomb-get-sfx.mp3")

const VIDAS_INICIAIS: int = 2
const PONTOS_POR_VIDA: int = 10000
const BOMBAS_INICIAIS: int = 1
const BOMBAS_MAXIMAS: int = 4

var pontuacao: int = 0
var vidas: int = VIDAS_INICIAIS
var bombas: int = BOMBAS_INICIAIS
var proxima_vida_extra: int = PONTOS_POR_VIDA
var ultimo_checkpoint: Vector2
var checkpoint_ativado: bool = false
var ponto_inicial: Vector2
var ponto_inicial_registrado: bool = false
var silenciar_som_pontuacao: bool = false
var silenciar_sons_inimigos: bool = false

signal vida_perdida
signal game_over
signal pontuacao_alterada(nova_pontuacao: int)
signal vidas_alteradas(novas_vidas: int)
signal bombas_alteradas(novas_bombas: int)

func adicionar_pontos(pontos: int) -> void:
	if pontos <= 0:
		return
	pontuacao += pontos
	pontuacao_alterada.emit(pontuacao)
	if not silenciar_som_pontuacao:
		_tocar_som(SOM_PONTOS)
	while pontuacao >= proxima_vida_extra:
		proxima_vida_extra += PONTOS_POR_VIDA
		vidas += 1
		vidas_alteradas.emit(vidas)
		_tocar_som(SOM_VIDA_EXTRA)

func perder_vida() -> void:
	if vidas <= 0:
		return
	vidas -= 1
	vidas_alteradas.emit(vidas)
	if vidas == 0:
		game_over.emit()
	else:
		vida_perdida.emit()


func adicionar_bombas(quantidade: int = 1) -> void:
	if quantidade <= 0 or bombas >= BOMBAS_MAXIMAS:
		return
	var bombas_anteriores := bombas
	bombas = mini(bombas + quantidade, BOMBAS_MAXIMAS)
	if bombas != bombas_anteriores:
		bombas_alteradas.emit(bombas)
		_tocar_som(SOM_BOMBA)


func consumir_bomba() -> bool:
	if bombas <= 0:
		return false
	bombas -= 1
	bombas_alteradas.emit(bombas)
	return true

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

# Prepara uma nova tentativa, preservando a pontuação.
func preparar_continuacao() -> void:
	vidas = VIDAS_INICIAIS
	bombas = BOMBAS_INICIAIS

	# A próxima vida extra continua respeitando a pontuação atual.
	proxima_vida_extra = (
		(pontuacao / PONTOS_POR_VIDA) + 1
	) * PONTOS_POR_VIDA

	# Remove o checkpoint da tentativa anterior.
	ultimo_checkpoint = Vector2.ZERO
	checkpoint_ativado = false
	ponto_inicial = Vector2.ZERO
	ponto_inicial_registrado = false

	silenciar_som_pontuacao = false
	silenciar_sons_inimigos = false

	vidas_alteradas.emit(vidas)
	bombas_alteradas.emit(bombas)


# Inicia uma partida completamente nova.
func reiniciar_jogo() -> void:
	pontuacao = 0
	vidas = VIDAS_INICIAIS
	bombas = BOMBAS_INICIAIS
	proxima_vida_extra = PONTOS_POR_VIDA

	ultimo_checkpoint = Vector2.ZERO
	checkpoint_ativado = false
	ponto_inicial = Vector2.ZERO
	ponto_inicial_registrado = false

	silenciar_som_pontuacao = false
	silenciar_sons_inimigos = false

	pontuacao_alterada.emit(pontuacao)
	vidas_alteradas.emit(vidas)
	bombas_alteradas.emit(bombas)

func _tocar_som(som: AudioStream) -> void:
	var jogador_sfx := AudioStreamPlayer.new()
	jogador_sfx.stream = som
	jogador_sfx.finished.connect(jogador_sfx.queue_free)
	jogador_sfx.volume_db = -5
	add_child(jogador_sfx)
	jogador_sfx.play()
