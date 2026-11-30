extends Area2D

func _ready() -> void:
	body_entered.connect(_ao_jogador_entrar)

func _ao_jogador_entrar(body: CharacterBody2D) -> void:
	if body.is_in_group("player"):
		GameManager.registrar_checkpoint(global_position)
		$CollisionShape2D.set_deferred("disabled", true)
