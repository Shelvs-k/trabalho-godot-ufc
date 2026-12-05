extends Inimigo
class_name GiantSkeleton

## Comportamento exclusivo do miniboss. Os nomes das animações desta cena
## diferem dos usados pelos inimigos comuns: "hit" e "dead".

@export_group("Movimento")
@export var velocidade: float = 90.0
@export var distancia_ataque: float = 300.0
@export var distancia_vertical_ataque: float = 250.0

@export_group("Combate")
@export var intervalo_ataque: float = 2.0
@export var tempo_invulnerabilidade_comum: float = 1.0

@export_group("Investida do ataque")
@export var velocidade_investida: float = 320.0
@export var duracao_investida: float = 0.25

@export_group("Frames de ataque")
@export var frames_attack: Array[int] = [9, 10, 11, 12]

enum Estado { IDLE, WALK, ATTACK, HIT }

var estado: Estado = Estado.IDLE
var posicao_base_hitbox: Vector2
var deslocamento_hitbox_do_sprite: Vector2
var direcao_investida: float = 1.0
var tempo_investida_restante: float = 0.0
var tempo_ate_proximo_ataque: float = 0.0
var tempo_invulneravel_comum_restante: float = 0.0
var batalha_iniciada: bool = false
var recebeu_dano_spell_card: bool = false
var hitboxes_atingidas: Array[Node] = []

@onready var detector_batalha: Area2D = $DetectorBatalha
@onready var detector_batalha_shape: CollisionShape2D = $DetectorBatalha/Colisão
@onready var ponto_checkpoint_batalha: Marker2D = $PontoCheckpointBatalha

signal batalha_comecou


func _ready() -> void:
	super._ready()
	posicao_base_hitbox = hitbox_shape.position
	deslocamento_hitbox_do_sprite = posicao_base_hitbox - sprite.position
	_atualizar_orientacao_hitbox()
	if not detector_batalha.body_entered.is_connected(_on_detector_batalha_body_entered):
		detector_batalha.body_entered.connect(_on_detector_batalha_body_entered)
	if not hitbox.area_entered.is_connected(_on_hitbox_area_entered):
		hitbox.area_entered.connect(_on_hitbox_area_entered)
	if not sprite.frame_changed.is_connected(_atualizar_hitbox):
		sprite.frame_changed.connect(_atualizar_hitbox)
	if not sprite.animation_finished.is_connected(_on_animation_finished):
		sprite.animation_finished.connect(_on_animation_finished)
	_tocar_animacao("idle")


func _physics_process(delta: float) -> void:
	if inimigo_morto:
		return

	aplicar_gravidade(delta)
	if inimigo_morto:
		return

	tempo_invulneravel_comum_restante = maxf(
		tempo_invulneravel_comum_restante - delta,
		0.0
	)
	if not batalha_iniciada:
		velocity.x = 0.0
		desativar_hitbox()
		if estado != Estado.HIT:
			estado = Estado.IDLE
			_tocar_animacao("idle")
		move_and_slide()
		return

	if tempo_ate_proximo_ataque > 0.0:
		tempo_ate_proximo_ataque = maxf(tempo_ate_proximo_ataque - delta, 0.0)

	match estado:
		Estado.IDLE, Estado.WALK:
			_atualizar_movimento()
		Estado.ATTACK:
			_atualizar_investida(delta)
		Estado.HIT:
			velocity.x = 0.0

	move_and_slide()
	_verificar_jogador_na_hitbox()


func _on_detector_batalha_body_entered(body: Node2D) -> void:
	if batalha_iniciada or not body.is_in_group("player"):
		return

	batalha_iniciada = true
	GameManager.registrar_checkpoint(ponto_checkpoint_batalha.global_position)
	detector_batalha.set_deferred("monitoring", false)
	detector_batalha_shape.set_deferred("disabled", true)
	batalha_comecou.emit()


func _atualizar_movimento() -> void:
	var deteccao := detectar_reimu()
	if not deteccao.detectada:
		estado = Estado.IDLE
		velocity.x = 0.0
		_tocar_animacao("idle")
		return

	var distancia_horizontal := absf(reimu.global_position.x - global_position.x)
	var distancia_vertical := absf(reimu.global_position.y - global_position.y)
	if distancia_horizontal <= distancia_ataque \
	and distancia_vertical <= distancia_vertical_ataque \
	and tempo_ate_proximo_ataque <= 0.0:
		_iniciar_ataque(deteccao.direcao)
		return

	if distancia_horizontal > distancia_ataque:
		estado = Estado.WALK
		velocity.x = deteccao.direcao * velocidade
		sprite.flip_h = deteccao.direcao < 0.0
		_atualizar_orientacao_hitbox()
		_tocar_animacao("walk")
	else:
		estado = Estado.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 500.0)
		_tocar_animacao("idle")


func _iniciar_ataque(direcao: float) -> void:
	estado = Estado.ATTACK
	direcao_investida = direcao if not is_zero_approx(direcao) else 1.0
	tempo_investida_restante = duracao_investida
	velocity.x = 0.0
	sprite.flip_h = direcao_investida < 0.0
	_atualizar_orientacao_hitbox()
	hitboxes_atingidas.clear()
	desativar_hitbox()
	_tocar_animacao("attack")


func _atualizar_investida(delta: float) -> void:
	if tempo_investida_restante <= 0.0:
		velocity.x = 0.0
		return

	tempo_investida_restante = maxf(tempo_investida_restante - delta, 0.0)
	velocity.x = direcao_investida * velocidade_investida
	if tempo_investida_restante <= 0.0:
		velocity.x = 0.0


func _atualizar_orientacao_hitbox() -> void:
	var deslocamento := deslocamento_hitbox_do_sprite
	if sprite.flip_h:
		deslocamento.x = -deslocamento.x

	# Usa o transform do Sprite como referência para que o deslocamento editado
	# acompanhe o pivô visual e a escala aplicada ao miniboss.
	hitbox_shape.global_position = sprite.to_global(deslocamento)


func _atualizar_hitbox() -> void:
	if estado != Estado.ATTACK or sprite.animation != "attack":
		desativar_hitbox()
		return
	definir_hitbox_ativa(sprite.frame in frames_attack)


func _on_hitbox_area_entered(area: Area2D) -> void:
	acertar_reimu(area, hitboxes_atingidas)


func _verificar_jogador_na_hitbox() -> void:
	if not hitbox.monitoring or hitbox_shape.disabled:
		return
	for area in hitbox.get_overlapping_areas():
		acertar_reimu(area, hitboxes_atingidas)


## Ataques comuns só são aceitos fora do ataque e depois do período de um segundo.
func receber_dano(valor: int, origem: Vector2, atacante: Node = null) -> void:
	if not batalha_iniciada \
	or inimigo_morto \
	or valor <= 0 \
	or estado == Estado.ATTACK \
	or estado == Estado.HIT \
	or tempo_invulneravel_comum_restante > 0.0:
		return

	tempo_invulneravel_comum_restante = tempo_invulnerabilidade_comum
	_aplicar_dano(valor, atacante, true)


## Chamado exclusivamente pela Spell Card. A marcação da origem é explícita,
## portanto ataques comuns que causem 25 de dano continuam sendo ataques comuns.
func receber_dano_spell_card(valor: int, origem: Vector2, atacante: Node = null) -> void:
	if not batalha_iniciada \
	or inimigo_morto \
	or valor <= 0 \
	or recebeu_dano_spell_card:
		return

	recebeu_dano_spell_card = true
	_aplicar_dano(valor, atacante, true, true)


func _aplicar_dano(
	valor: int,
	atacante: Node,
	tocar_hit: bool,
	reiniciar_hit: bool = false
) -> void:
	_tocar_som_dano()
	vida = maxi(0, vida - valor)
	if vida == 0:
		morrer(atacante)
		return

	if not tocar_hit:
		return

	# Não há impulso ou alteração de velocidade por dano neste miniboss.
	velocity.x = 0.0
	desativar_hitbox()
	estado = Estado.HIT
	if reiniciar_hit:
		sprite.play("hit")
		sprite.set_frame_and_progress(0, 0.0)
	else:
		_tocar_animacao("hit")


func _on_animation_finished() -> void:
	if inimigo_morto:
		if sprite.animation == "dead":
			queue_free()
		return

	match sprite.animation:
		"attack":
			desativar_hitbox()
			velocity.x = 0.0
			tempo_investida_restante = 0.0
			tempo_ate_proximo_ataque = intervalo_ataque
			estado = Estado.IDLE
		"hit":
			if estado == Estado.HIT:
				estado = Estado.IDLE


## Mantém a pontuação, a desativação de colisões e o sinal da classe-base,
## adaptando somente o nome da animação final desta cena.
func morrer(causador: Node = null) -> void:
	if inimigo_morto:
		return
	inimigo_morto = true
	if is_instance_valid(causador) and causador.is_in_group("player"):
		causador.controles_bloqueados = true
		gerar_drops()
		GameManager.adicionar_bombas(1)
	_desativar_areas_de_combate()
	morreu.emit()
	if hurtbox:
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	if hurtbox_shape:
		hurtbox_shape.set_deferred("disabled", true)
	if physics_shape:
		physics_shape.set_deferred("disabled", true)
	velocity = Vector2.ZERO
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("dead"):
		sprite.play("dead")
	else:
		queue_free()


func _tocar_animacao(nome: String) -> void:
	if sprite.animation != nome:
		sprite.play(nome)
