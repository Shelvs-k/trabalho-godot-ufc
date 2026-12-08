
extends Button

@export var texto: String = "Botão":
	set(valor):
		texto = valor
		_atualizar_texto()

@onready var som_hover: AudioStreamPlayer = $SomHover
@onready var som_clique: AudioStreamPlayer = $SomClique

@export_group("Aparência")

@export var cor_normal: Color = Color("#A0A0A0")
@export var cor_hover: Color = Color.WHITE
@export var cor_contorno: Color = Color("#D83245")
@export var tamanho_contorno: int = 3
@export var escala_hover: float = 1.08
@export var duracao_transicao: float = 0.2


@export_group("Configuração")

@export var tamanho_fonte: int = 32:
	set(valor):
		tamanho_fonte = valor
		if is_node_ready():
			_atualizar_aparencia()
			_atualizar_tamanho_minimo()
@export var distancia_seta: int = 12


@export_group("Seleção")

@export var cor_seta: Color = Color.WHITE
@export var cor_brilho_seta: Color = Color("#E83245")
@export var velocidade_brilho: float = 1.0


@export_group("Pressionamento")

@export var duracao_pressao: float = 1.0
@export var intervalo_piscada: float = 0.08
@export var cor_pressao: Color = Color("#E83245")


var tween_visual: Tween
var tween_brilho_seta: Tween
var tween_pressao: Tween

var escala_original: Vector2
var pressionando: bool = false

signal botao_pressionado

func _ready() -> void:
	text = ""

	$Conteudo/Texto.modulate = cor_normal
	$Conteudo/Seta.modulate.a = 0.0

	$Conteudo/Seta.add_theme_color_override(
		"font_color",
		cor_seta
	)

	_atualizar_texto()
	_atualizar_aparencia()
	await get_tree().process_frame
	_atualizar_tamanho_minimo()
	_atualizar_pivo()

	escala_original = scale

	resized.connect(_atualizar_pivo)

	mouse_entered.connect(_ao_mouse_entrar)
	mouse_exited.connect(_ao_mouse_sair)

	focus_entered.connect(_ao_receber_foco)
	focus_exited.connect(_ao_perder_foco)

	pressed.connect(_animar_pressao)

func _atualizar_tamanho_minimo() -> void:
	if not is_node_ready():
		return

	var tamanho_conteudo = $Conteudo.get_combined_minimum_size()
	var altura_minima := maxf(tamanho_conteudo.y, tamanho_fonte * 1.5)

	custom_minimum_size = Vector2(
		tamanho_conteudo.x,
		altura_minima
	)

func _atualizar_texto() -> void:
	if is_node_ready():
		$Conteudo/Texto.text = texto


func _atualizar_pivo() -> void:
	pivot_offset = size / 2


func _atualizar_aparencia() -> void:
	$Conteudo/Texto.add_theme_font_size_override(
		"font_size",
		tamanho_fonte
	)

	$Conteudo/Seta.add_theme_font_size_override(
		"font_size",
		tamanho_fonte
	)

	$Conteudo/Texto.add_theme_constant_override(
		"outline_size",
		tamanho_contorno
	)

	$Conteudo/Seta.add_theme_constant_override(
		"outline_size",
		tamanho_contorno
	)

	$Conteudo.add_theme_constant_override(
		"separation",
		distancia_seta
	)


func _atualizar_brilho_seta(intensidade: float) -> void:
	$Conteudo/Seta.add_theme_color_override(
		"font_outline_color",
		cor_brilho_seta * intensidade
	)


func _iniciar_brilho_seta() -> void:
	if tween_brilho_seta and tween_brilho_seta.is_running():
		tween_brilho_seta.kill()

	tween_brilho_seta = create_tween()
	tween_brilho_seta.set_loops()
	tween_brilho_seta.set_trans(Tween.TRANS_SINE)
	tween_brilho_seta.set_ease(Tween.EASE_IN_OUT)

	tween_brilho_seta.tween_method(
		_atualizar_brilho_seta,
		0.1,
		1.0,
		velocidade_brilho
	)

	tween_brilho_seta.tween_method(
		_atualizar_brilho_seta,
		1.0,
		0.1,
		velocidade_brilho
	)


func _ao_mouse_entrar() -> void:
	if pressionando:
		return
	_animar_hover(true)
	if not disabled:
		som_hover.play()


func _ao_mouse_sair() -> void:
	if pressionando:
		return
	_animar_hover(false)


func _animar_hover(ativo: bool) -> void:
	if tween_visual and tween_visual.is_running():
		tween_visual.kill()

	var cor = cor_hover if ativo else cor_normal
	var escala = escala_original * escala_hover if ativo else escala_original

	$Conteudo/Texto.add_theme_color_override(
		"font_outline_color",
		cor_contorno if ativo else Color.TRANSPARENT
	)

	$Conteudo/Texto.add_theme_constant_override(
		"outline_size",
		tamanho_contorno if ativo else 0
	)

	tween_visual = create_tween()
	tween_visual.set_parallel(true)

	tween_visual.tween_property(
		$Conteudo/Texto,
		"modulate",
		cor,
		duracao_transicao
	)

	tween_visual.tween_property(
		self,
		"scale",
		escala,
		duracao_transicao
	)


func _ao_receber_foco() -> void:
	$Conteudo/Seta.modulate.a = 1.0
	_iniciar_brilho_seta()


func _ao_perder_foco() -> void:
	if tween_brilho_seta and tween_brilho_seta.is_running():
		tween_brilho_seta.kill()

	_atualizar_brilho_seta(0.0)
	$Conteudo/Seta.modulate.a = 0.0


func _definir_cor_pressao(cor: Color) -> void:
	$Conteudo/Texto.modulate = cor

	$Conteudo/Seta.add_theme_color_override(
		"font_color",
		cor
	)


func _atualizar_animacao_pressao(tempo: float) -> void:
	var intervalo = maxf(intervalo_piscada, 0.001)
	var etapa = int(floor(tempo / intervalo))

	var cor = Color.WHITE if etapa % 2 == 0 else cor_pressao

	_definir_cor_pressao(cor)


func _animar_pressao() -> void:
	pressionando = true
	som_clique.play()
	if tween_pressao and tween_pressao.is_running():
		tween_pressao.kill()

	if tween_visual and tween_visual.is_running():
		tween_visual.kill()

	if tween_brilho_seta and tween_brilho_seta.is_running():
		tween_brilho_seta.kill()

	var duracao = maxf(duracao_pressao, 0.001)

	tween_pressao = create_tween()

	tween_pressao.tween_method(
		_atualizar_animacao_pressao,
		0.0,
		duracao,
		duracao
	)

	tween_pressao.finished.connect(_finalizar_pressao)

func _finalizar_pressao() -> void:
	pressionando = false

	# Restaura cor, contorno e escala de acordo com o mouse.
	_animar_hover(is_hovered())

	$Conteudo/Seta.add_theme_color_override(
		"font_color",
		cor_seta
	)

	if tween_brilho_seta and tween_brilho_seta.is_running():
		tween_brilho_seta.kill()

	_atualizar_brilho_seta(0.0)

	# A seta desaparece mesmo que o botão continue selecionado.
	$Conteudo/Seta.modulate.a = 0.0
	botao_pressionado.emit()
