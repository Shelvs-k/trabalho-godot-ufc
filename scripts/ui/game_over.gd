
extends Control

const CENA_PRINCIPAL: String = "res://scenes/levels/fase_1.tscn"
const ARQUIVO_CREDITOS: String = "res://creditos.txt"

@onready var botao_continuar: Button = $Botoes/Continuar
@onready var botao_novo_jogo: Button = $Botoes/NovoJogo
@onready var botao_creditos: Button = $Botoes/Creditos
@onready var botao_menu: Button = $"Botoes/Menu Inicial"

@onready var botoes: VBoxContainer = $Botoes
@onready var painel_creditos: PanelContainer = $PainelCreditos
@onready var texto_creditos: RichTextLabel = $PainelCreditos/Conteudo/Texto
@onready var botao_fechar: Button = $PainelCreditos/Conteudo/Fechar


func _ready() -> void:
	botao_continuar.botao_pressionado.connect(_continuar)
	botao_continuar.pressed.connect(bloquear_botoes)
	botao_novo_jogo.botao_pressionado.connect(_novo_jogo)
	botao_novo_jogo.pressed.connect(bloquear_botoes)
	botao_creditos.botao_pressionado.connect(_mostrar_creditos)
	botao_creditos.pressed.connect(bloquear_botoes)
	botao_fechar.botao_pressionado.connect(_fechar_creditos)
	botao_fechar.pressed.connect(desbloquear_botoes)
	botao_menu.botao_pressionado.connect(_voltar_menu_inicial)
	botao_menu.pressed.connect(bloquear_botoes)

func limpar_foco() -> void:
	var botao_atual = get_viewport().gui_get_focus_owner()
	if botao_atual:
		botao_atual.release_focus()

func bloquear_botoes() -> void:
	botao_continuar.disabled = true
	botao_novo_jogo.disabled = true
	botao_creditos.disabled = true
	botao_menu.disabled = true

func desbloquear_botoes() -> void:
	botao_continuar.disabled = false
	botao_novo_jogo.disabled = false
	botao_creditos.disabled = false
	botao_menu.disabled = false

func _continuar() -> void:
	GameManager.preparar_continuacao()
	await Transition.trocar_cena(CENA_PRINCIPAL)


func _novo_jogo() -> void:
	GameManager.reiniciar_jogo()
	await Transition.trocar_cena(CENA_PRINCIPAL)


func _mostrar_creditos() -> void:
	var arquivo := FileAccess.open(ARQUIVO_CREDITOS, FileAccess.READ)

	if arquivo == null:
		texto_creditos.text = "Não foi possível carregar os créditos."
	else:
		texto_creditos.text = arquivo.get_as_text()
		arquivo.close()
	limpar_foco()
	botoes.visible = false
	painel_creditos.visible = true


func _fechar_creditos() -> void:
	limpar_foco()
	painel_creditos.visible = false
	botoes.visible = true

func _voltar_menu_inicial() -> void:
	limpar_foco()
	Transition.trocar_cena("res://scenes/ui/main_menu.tscn")
