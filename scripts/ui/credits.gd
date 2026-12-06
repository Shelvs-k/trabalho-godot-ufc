extends Control

@onready var anim = $AnimationPlayer
@onready var credits = $"Créditos principais"

var pulou_creditos: bool = false
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if anim and anim.has_animation("ending"):
		anim.play("ending")
		await anim.animation_finished

	if not pulou_creditos:
		iniciar_creditos()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if Input.is_anything_pressed() and not pulou_creditos:
		pulou_creditos = true
		pular_creditos()

func pular_creditos() -> void:
	var musica = $"Menu Inicial"
	var tween = create_tween()
	tween.set_parallel(true)
	if musica:
		tween.tween_property(musica, "volume_db", -45, 2)
	if anim.is_playing():
		tween.tween_property($"Creditos iniciais", "modulate:a", 0, 2)
	tween.tween_property(credits, "modulate:a", 0, 2)
	await tween.finished
	get_tree().change_scene_to_file("res://scenes/ui/win_screen.tscn")

func iniciar_creditos() -> void:
	var tamanho = credits.get_line_count() * credits.get_line_height()
	var tween = create_tween()

	tween.tween_property(
		credits,
		"position",
		Vector2(credits.position.x, -tamanho * 1.2),
		60.0
	)
	await tween.finished
	get_tree().change_scene_to_file("res://scenes/ui/win_screen.tscn")
