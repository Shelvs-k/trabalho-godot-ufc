extends Node

const SOM_PONTOS: AudioStream = preload("res://audio/SFX/itemcollect-sfx.mp3")
const SOM_VIDA_EXTRA: AudioStream = preload("res://audio/SFX/life-get-sfx.mp3")
const SOM_BOMBA: AudioStream = preload("res://audio/SFX/bomb-get-sfx.mp3")
const SOM_PODER: AudioStream = preload("res://audio/SFX/powerup-sfx.mp3")
const CAMINHO_CONFIG: String = "user://settings.cfg"
const BARRAMENTOS_AUDIO: Array[String] = [
	"Master",
	"Music",
    "SFX"
]

const VIDAS_INICIAIS: int = 2
const PONTOS_POR_VIDA: int = 10000
const BOMBAS_INICIAIS: int = 1
const BOMBAS_MAXIMAS: int = 4
const PODER_MAXIMO: float = 4.00

var pontuacao: int = 0
var vidas: int = VIDAS_INICIAIS
var bombas: int = BOMBAS_INICIAIS
var poder: float = 0.00
var proxima_vida_extra: int = PONTOS_POR_VIDA
var ultimo_checkpoint: Vector2
var checkpoint_ativado: bool = false
var ponto_inicial: Vector2
var ponto_inicial_registrado: bool = false
var silenciar_som_pontuacao: bool = false
var silenciar_sons_inimigos: bool = false
var jogador_som_pontuacao: AudioStreamPlayer

var ofudas: int = 0

signal vida_perdida
signal game_over
signal pontuacao_alterada(nova_pontuacao: int)
signal vidas_alteradas(novas_vidas: int)
signal bombas_alteradas(novas_bombas: int)
signal poder_alterado(novo_poder: float)
signal mensagem_item(mensagem: String)

func _ready() -> void:
	carregar_configuracoes()
	jogador_som_pontuacao = AudioStreamPlayer.new()
	jogador_som_pontuacao.stream = SOM_PONTOS
	jogador_som_pontuacao.bus = "SFX"
	add_child(jogador_som_pontuacao)

func adicionar_pontos(pontos: int) -> void:
	if pontos <= 0:
		return
	pontuacao += pontos
	pontuacao_alterada.emit(pontuacao)
	if not silenciar_som_pontuacao and not jogador_som_pontuacao.playing:
		jogador_som_pontuacao.play()
	while pontuacao >= proxima_vida_extra:
		proxima_vida_extra += PONTOS_POR_VIDA
		vidas += 1
		vidas_alteradas.emit(vidas)
		_tocar_som(SOM_VIDA_EXTRA)

func perder_vida() -> void:
	if vidas <= 0:
		return
	vidas -= 1
	poder = 0
	bombas = 1
	vidas_alteradas.emit(vidas)
	poder_alterado.emit(poder)
	bombas_alteradas.emit(bombas)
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

func adicionar_ofudas(quantidade: int) -> void:
	if quantidade <= 0:
		return
	ofudas += quantidade
	_tocar_som(SOM_PODER)

func adicionar_poder(quantidade: float) -> void:
	if quantidade <= 0.0 or poder >= PODER_MAXIMO:
		return
	var poder_anterior := poder
	poder = minf(poder + quantidade, PODER_MAXIMO)
	if is_equal_approx(poder, poder_anterior):
		return
	poder_alterado.emit(poder)
	if floori(poder) + 0.0001 > floori(poder_anterior) + 0.0001:
		_tocar_som(SOM_PODER)

func zerar_poder() -> void:
	if is_zero_approx(poder):
		return
	poder = 0.0
	poder_alterado.emit(poder)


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
	ofudas = 0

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
	ofudas = 0
	poder = 0

	ultimo_checkpoint = Vector2.ZERO
	checkpoint_ativado = false
	ponto_inicial = Vector2.ZERO
	ponto_inicial_registrado = false

	silenciar_som_pontuacao = false
	silenciar_sons_inimigos = false

	pontuacao_alterada.emit(pontuacao)
	vidas_alteradas.emit(vidas)
	bombas_alteradas.emit(bombas)
	poder_alterado.emit(poder)

func processar_item(
	item: Item,
	coletor: Node2D,
	tipo: Item.Tipo,
	quantidade: float
) -> void:
	if not is_instance_valid(item):
		return
	if quantidade <= 0.0:
		item.coletado = false
		return
	var aplicado := false
	match tipo:
		Item.Tipo.POWER:
			if poder < PODER_MAXIMO:
				var poder_anterior := poder
				adicionar_poder(quantidade)
				aplicado = poder > poder_anterior
		Item.Tipo.BOMBA:
			if bombas < BOMBAS_MAXIMAS:
				var bombas_anteriores := bombas
				adicionar_bombas(roundi(quantidade))
				aplicado = bombas > bombas_anteriores
		Item.Tipo.OFUDA:
			adicionar_ofudas(roundi(quantidade))
			aplicado = roundi(quantidade) > 0
		Item.Tipo.CURA:
			if coletor.has_method("curar"):
				coletor.curar(roundi(quantidade))
			vidas += 1
			vidas_alteradas.emit(vidas)
			_tocar_som(SOM_VIDA_EXTRA)
			aplicado = true
	if aplicado:
		match tipo:
			Item.Tipo.OFUDA:
				mensagem_item.emit(item.icone_coleta, "+1 DANO")
			Item.Tipo.CURA:
				mensagem_item.emit(item.icone_coleta, "+1 HP | +1 VIDA")
		item.queue_free()
	else:
		item.coletado = false

func carregar_configuracoes() -> void:
	var config := ConfigFile.new()
	var erro := config.load(CAMINHO_CONFIG)

	if erro != OK and erro != ERR_FILE_NOT_FOUND:
		push_error("Erro ao carregar configurações.")
		return

	for nome_bus in BARRAMENTOS_AUDIO:
		var indice := AudioServer.get_bus_index(nome_bus)

		if indice == -1:
			push_error("Barramento não encontrado: " + nome_bus)
			continue

		var volume: float = config.get_value(
			"Audio",
			nome_bus,
			1.0
		)

		AudioServer.set_bus_volume_linear(
			indice,
			clampf(volume, 0.0, 1.0)
		)

	if erro == ERR_FILE_NOT_FOUND:
		salvar_configuracoes()

func salvar_configuracoes() -> void:
	var config := ConfigFile.new()

	for nome_bus in BARRAMENTOS_AUDIO:
		var indice := AudioServer.get_bus_index(nome_bus)

		if indice == -1:
			continue

		var volume := AudioServer.get_bus_volume_linear(indice)

		config.set_value("Audio", nome_bus, volume)

	var erro := config.save(CAMINHO_CONFIG)

	if erro != OK:
		push_error("Erro ao salvar configurações.")

func _tocar_som(som: AudioStream) -> void:
	var jogador_sfx := AudioStreamPlayer.new()
	jogador_sfx.stream = som
	jogador_sfx.finished.connect(jogador_sfx.queue_free)
	jogador_sfx.bus = "SFX"
	add_child(jogador_sfx)
	jogador_sfx.play()
