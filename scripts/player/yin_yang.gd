extends ColorRect

@onready var material_shader: ShaderMaterial = material

var velocidade_rotacao := 0.0
var desacelerando := false

@export var aceleracao_rotacao := 8.0
@export var desaceleracao_rotacao := 9.0
@export var velocidade_maxima := 25.0

func _ready() -> void:
	material_shader.set_shader_parameter("progress", 0.25)
	material_shader.set_shader_parameter("opacity", 0.7)
	material_shader.set_shader_parameter("rotation", 0.0)

func _process(delta: float) -> void:
	if desacelerando:
		desacelerar_rotacao(delta)
	else:
		acelerar_rotacao(delta)
	if velocidade_rotacao == velocidade_maxima:
		desacelerando = true
	var angulo_atual: float = material.get_shader_parameter("rotation")
	angulo_atual += velocidade_rotacao * delta

	material.set_shader_parameter("rotation", angulo_atual)

func acelerar_rotacao(delta: float) -> void:
	velocidade_rotacao = move_toward(
		velocidade_rotacao,
		velocidade_maxima,
		aceleracao_rotacao * delta
	)


func desacelerar_rotacao(delta: float) -> void:
	velocidade_rotacao = move_toward(
		velocidade_rotacao,
		0.0,
		desaceleracao_rotacao * delta
	)
