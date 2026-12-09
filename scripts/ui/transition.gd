extends CanvasLayer

@onready var color_rect: ColorRect = $ColorRect

var tween: Tween

func _ready() -> void:
	color_rect.material.set_shader_parameter("rect_size", color_rect.size)
	layer = 20

func fechar(duracao: float = 1.0) -> void:
	if tween and tween.is_running():
		tween.kill()

	tween = create_tween()

	color_rect.material.set_shader_parameter("progress", 0.2)
	color_rect.material.set_shader_parameter("opacity", 0.0)
	color_rect.material.set_shader_parameter("rotation", 0.0)

	# ETAPA 1: Materialização e primeiro giro.
	tween.set_parallel(true)

	tween.tween_method(
		func(valor: float):
			color_rect.material.set_shader_parameter("opacity", valor),
		0.0, 1.0, duracao
	)

	tween.tween_method(
		func(valor: float):
			color_rect.material.set_shader_parameter("rotation", valor),
		0.0, TAU, duracao
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	# ETAPA 2: Pausa de meio segundo.
	tween.chain().tween_interval(0.5)

	# ETAPA 3: Expansão e giro contrário.
	tween.chain().set_parallel(true)

	tween.tween_method(
		func(valor: float):
			color_rect.material.set_shader_parameter("progress", valor),
		0.2, 2.0, duracao
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	tween.tween_method(
		func(valor: float):
			color_rect.material.set_shader_parameter("rotation", valor),
		TAU, 0.0, duracao
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished


func abrir(duracao: float = 1.0) -> void:
	if tween and tween.is_running():
		tween.kill()

	tween = create_tween()

	color_rect.material.set_shader_parameter("progress", 2.0)
	color_rect.material.set_shader_parameter("opacity", 1.0)
	color_rect.material.set_shader_parameter("rotation", 0.0)

	# ETAPA 1: Retração e primeiro giro.
	tween.set_parallel(true)

	tween.tween_method(
		func(valor: float):
			color_rect.material.set_shader_parameter("progress", valor),
		2.0, 0.2, duracao
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	tween.tween_method(
		func(valor: float):
			color_rect.material.set_shader_parameter("rotation", valor),
		0.0, TAU, duracao
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	# ETAPA 2: Pausa de meio segundo.
	tween.chain().tween_interval(0.5)

	# ETAPA 3: Desaparecimento e giro contrário.
	tween.chain().set_parallel(true)

	tween.tween_method(
		func(valor: float):
			color_rect.material.set_shader_parameter("opacity", valor),
		1.0, 0.0, duracao
	)

	tween.tween_method(
		func(valor: float):
			color_rect.material.set_shader_parameter("rotation", valor),
		TAU, 0.0, duracao
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished


func trocar_cena(caminho: String) -> void:
	# Fecha a tela completamente.
	await fechar()
	# Solicita a mudança de cena.
	var erro := get_tree().change_scene_to_file(caminho)
	# Caso ocorra algum erro, reabre a tela.
	if erro != OK:
		push_error("Erro ao trocar de cena: " + caminho)
		await abrir()
		return
	# Aguarda a nova cena ser carregada.
	await get_tree().scene_changed
	if get_tree().paused:
		get_tree().paused = false
	# Revela a nova cena.
	await abrir()
