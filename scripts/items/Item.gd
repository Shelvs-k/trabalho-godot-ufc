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
@export var velocidade_atracao: float = 750.0
@export var icone_coleta: Texture2D

var atraindo: bool = false
var jogador: Node2D = null

@onready var anim: AnimationPlayer = get_node_or_null("AnimationPlayer") as AnimationPlayer
@onready var detector: Area2D = get_node_or_null("Detector") as Area2D

var coletado: bool = false

func _ready() -> void:
	body_entered.connect(_ao_colidir)
	item_coletado.connect(GameManager.processar_item)
	if anim and anim.has_animation("fly"):
		anim.play("fly")
	if detector:
		detector.body_entered.connect(_ao_detectar_jogador)

func _physics_process(delta: float) -> void:
	if tipo == Tipo.POWER and GameManager.poder >= GameManager.PODER_MAXIMO:
		atraindo = false
		jogador = null
		return

	if not atraindo:
		return
	if not is_instance_valid(jogador):
		atraindo = false
		jogador = null
		return

	global_position = global_position.move_toward(
		jogador.global_position,
		velocidade_atracao * delta
	)

func _ao_colidir(body: Node2D) -> void:
	if coletado or not body.is_in_group("player"):
		return
	coletado = true
	item_coletado.emit(self, body, tipo, quantidade)
	
func _ao_detectar_jogador(body: Node2D) -> void:
	if tipo != Tipo.POWER and tipo != Tipo.CURA:
		return
	if tipo == Tipo.POWER and GameManager.poder >= GameManager.PODER_MAXIMO:
		return
	if body.is_in_group("player"):
		jogador = body
		atraindo = true
