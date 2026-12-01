extends Node2D
class_name SpellCard

signal concluida

@export_range(0.1, 10.0, 0.1) var duracao_execucao: float = 2.0

@onready var som_ativacao: AudioStreamPlayer = $SomAtivacao


func _ready() -> void:
	_aplicar_dano_inicial()
	som_ativacao.play()
	await get_tree().create_timer(duracao_execucao).timeout
	concluida.emit()
	queue_free()


func _aplicar_dano_inicial() -> void:
	var causador := get_tree().get_first_node_in_group("player")
	GameManager.silenciar_som_pontuacao = true
	GameManager.silenciar_sons_inimigos = true
	for no in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(no):
			continue
		var inimigo := no as Inimigo
		if inimigo == null or inimigo.inimigo_morto:
			continue
		if inimigo.has_method("receber_dano_spell_card"):
			inimigo.receber_dano_spell_card(25, global_position, causador)
		else:
			inimigo.receber_dano(25, global_position, causador)
	GameManager.silenciar_som_pontuacao = false
	GameManager.silenciar_sons_inimigos = false
