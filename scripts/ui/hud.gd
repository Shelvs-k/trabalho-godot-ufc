extends CanvasLayer

@onready var vinheta_vida_baixa: ColorRect = $VinhetaVidaBaixa
@onready var material_vinheta: ShaderMaterial = vinheta_vida_baixa.material
@onready var pontuacao: Label = $Interface/Points/Valor
@onready var poder: Label = $Interface/Power/Valor
@onready var vidas: Label = $Interface/HP/Vidas
@onready var mensagem_item: HBoxContainer = $MensagemItem
@onready var icone_item: TextureRect = $MensagemItem/IconeItem
@onready var texto_item: Label = $MensagemItem/TextoItem
@onready var coracoes: Array[TextureRect] = [
	$Interface/HP/Coracao,
	$Interface/HP/Coracao2,
	$Interface/HP/Coracao3,
	$Interface/HP/Coracao4,
	$Interface/HP/Coracao5
]
@onready var bombas: Array[TextureRect] = [
	$Interface/Bombas/Bomba,
	$Interface/Bombas/Bomba2,
	$Interface/Bombas/Bomba3,
	$Interface/Bombas/Bomba4
]
const PAUSE_MENU_SCENE = preload("res://scenes/ui/pause_menu.tscn")

var menu_pausa
var tween_mensagem: Tween

var jogador: Node
var animacao_aviso: Tween
var vida_anterior := -1
var bombas_anteriores := -1

func _ready() -> void:
	layer = 10
	jogador = get_tree().get_first_node_in_group("player")
	GameManager.pontuacao_alterada.connect(_atualizar_pontuacao)
	_atualizar_pontuacao(GameManager.pontuacao)
	GameManager.vidas_alteradas.connect(_atualizar_vidas)
	_atualizar_vidas(GameManager.vidas)
	GameManager.bombas_alteradas.connect(_atualizar_bombas)
	_atualizar_bombas(GameManager.bombas)
	GameManager.poder_alterado.connect(_atualizar_poder)
	_atualizar_poder(GameManager.poder)
	GameManager.mensagem_item.connect(_mostrar_mensagem_item)
	menu_pausa = PAUSE_MENU_SCENE.instantiate()
	add_child(menu_pausa)
	menu_pausa.z_index = 100
	if jogador == null:
		push_warning("HUD: nenhum jogador foi encontrado no grupo 'player'.")
		return

	if jogador.has_signal("vida_atualizada"):
		jogador.connect("vida_atualizada", _atualizar_vida)

	_atualizar_vida(int(jogador.get("vida")), int(jogador.get("vida_maxima")))

func _atualizar_vida(vida_atual: int, vida_maxima: int) -> void:
	# Atualiza os corações
	for i in range(coracoes.size()):
		coracoes[i].modulate = Color.WHITE if i < vida_atual else Color(0.25, 0.25, 0.25, 0.5)
	if vida_anterior != -1 and vida_atual > vida_anterior:
		for i in range(vida_anterior, vida_atual):
			if i < coracoes.size():
				_animar_icone(coracoes[i])
	vida_anterior = vida_atual
	# Verifica vida baixa
	var vida_baixa = vida_maxima > 0 and vida_atual * 100 <= vida_maxima * 20
	if vida_baixa:
		if vinheta_vida_baixa.visible:
			return
		vinheta_vida_baixa.visible = true
		material_vinheta.set_shader_parameter("opacity", 0.0)
		animacao_aviso = create_tween().set_loops()

		animacao_aviso.tween_property(
			material_vinheta,
			"shader_parameter/opacity",
			1.0,
			0.5
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

		animacao_aviso.tween_property(
			material_vinheta,
			"shader_parameter/opacity",
			0.0,
			0.5
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		if animacao_aviso:
			animacao_aviso.kill()
			animacao_aviso = null
		vinheta_vida_baixa.visible = false
		material_vinheta.set_shader_parameter("opacity", 0.0)

func _atualizar_pontuacao(nova_pontuacao: int) -> void:
	pontuacao.text = ": %06d" % nova_pontuacao

func _atualizar_poder(novo_poder: float) -> void:
	poder.text = ": %.2f" % novo_poder

func _atualizar_bombas(novas_bombas: int) -> void:
	for i in range(bombas.size()):
		bombas[i].modulate = Color.WHITE if i < novas_bombas else Color(0.25, 0.25, 0.25, 0.0)
	if bombas_anteriores != -1 and novas_bombas > bombas_anteriores:
		for i in range(bombas_anteriores, novas_bombas):
			if i < bombas.size():
				_animar_icone(bombas[i])
	bombas_anteriores = novas_bombas

func _atualizar_vidas(novas_vidas: int) -> void:
	vidas.text = " × %d" % novas_vidas

func _mostrar_mensagem_item(icone: Texture2D, mensagem: String) -> void:
	if tween_mensagem and tween_mensagem.is_running():
		tween_mensagem.kill()
	icone_item.texture = icone
	texto_item.text = mensagem
	mensagem_item.visible = true
	mensagem_item.modulate.a = 0.0
	tween_mensagem = create_tween()
	tween_mensagem.tween_property(
		mensagem_item,
		"modulate:a",
		1.0,
		0.25
	)
	tween_mensagem.tween_interval(1.5)
	tween_mensagem.tween_property(
		mensagem_item,
		"modulate:a",
		0.0,
		0.5
	)
	tween_mensagem.tween_callback(
		func(): mensagem_item.visible = false
	)

func _animar_icone(icone: TextureRect) -> void:
	var escala_original = icone.scale

	icone.pivot_offset = icone.size / 2
	icone.scale = escala_original * 0.75
	icone.modulate.a = 0.5

	var tween = create_tween()

	tween.set_parallel(true)

	tween.tween_property(
		icone,
		"scale",
		escala_original * 1.2,
		0.2
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		icone,
		"modulate:a",
		1.0,
		0.2
	)

	tween.chain().tween_property(
		icone,
		"scale",
		escala_original,
		0.15
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
