extends Control

signal controles_fechados

@onready var anim = $AnimationPlayer
@onready var botao_voltar: Button = $Container/Voltar

var fechando: bool = false

func _ready() -> void:
	modulate.a = 0.0
	anim.play("abrir")
	await get_tree().process_frame
	modulate.a = 1.0
	botao_voltar.botao_pressionado.connect(voltar_menu)


func voltar_menu() -> void:
	if fechando:
		return

	fechando = true
	anim.play("fechar")
	await anim.animation_finished

	controles_fechados.emit()
	queue_free()
