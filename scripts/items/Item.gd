class_name Item
extends Area2D

signal item_coletado(item: Item, coletor: Node2D, tipo: Tipo, quantidade: float)

enum Tipo {
	OFUDA,
	CURA,
	BOMBA,
	POWER
}

@export var tipo: Tipo = Tipo.POWER
@export var quantidade: float = 1.0

var coletado: bool = false

func _ready() -> void:
	body_entered.connect(_ao_colidir)
	item_coletado.connect(GameManager.processar_item)

func _ao_colidir(body: Node2D) -> void:
	if coletado or not body.is_in_group("player"):
		return
	coletado = true
	item_coletado.emit(self, body, tipo, quantidade)
