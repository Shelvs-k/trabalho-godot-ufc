extends Label

func configurar(dano: int) -> void:
	text = str(dano)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(	
		self,
		"position:y",
		position.y - 50.0,
		0.7
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(
		self,
		"modulate:a",
		0.0,
		0.7
	).set_delay(0.2)
	tween.chain().tween_callback(queue_free)
