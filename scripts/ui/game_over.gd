
extends Control

const CENA_PRINCIPAL: String = "res://scenes/levels/fase_1.tscn"
const ARQUIVO_CREDITOS: String = "res://creditos.txt"

@onready var botao_continuar: Button = $Botoes/Continuar
@onready var botao_novo_jogo: Button = $Botoes/NovoJogo
@onready var botao_creditos: Button = $Botoes/Creditos

@onready var botoes: VBoxContainer = $Botoes
@onready var painel_creditos: PanelContainer = $PainelCreditos
@onready var texto_creditos: RichTextLabel = $PainelCreditos/Conteudo/Texto
@onready var botao_fechar: Button = $PainelCreditos/Conteudo/Fechar


func _ready() -> void:
	botao_continuar.pressed.connect(_continuar)
	botao_novo_jogo.pressed.connect(_novo_jogo)
	botao_creditos.pressed.connect(_mostrar_creditos)
	botao_fechar.pressed.connect(_fechar_creditos)


func _continuar() -> void:
	GameManager.preparar_continuacao()
	get_tree().change_scene_to_file(CENA_PRINCIPAL)


func _novo_jogo() -> void:
	GameManager.reiniciar_jogo()
	get_tree().change_scene_to_file(CENA_PRINCIPAL)


func _mostrar_creditos() -> void:
	var arquivo := FileAccess.open(ARQUIVO_CREDITOS, FileAccess.READ)

	if arquivo == null:
		texto_creditos.text = "Não foi possível carregar os créditos."
	else:
		texto_creditos.text = arquivo.get_as_text()
		arquivo.close()

	botoes.visible = false
	painel_creditos.visible = true
	botao_fechar.grab_focus()


func _fechar_creditos() -> void:
	painel_creditos.visible = false
	botoes.visible = true
	botao_creditos.grab_focus()
