
extends CharacterBody2D

signal vida_atualizada(vida_atual: int, vida_maxima: int)

@onready var animReimu: AnimatedSprite2D = $Sprite
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/Colisão
@onready var alerta_vida_baixa: AudioStreamPlayer = $AlertaVidaBaixa
@onready var timer_alerta_vida_baixa: Timer = $TimerAlertaVidaBaixa
@onready var camera_jogador: Camera2D = $Camera2D

const SONS_ATAQUE: Array[AudioStream] = [
	preload("res://audio/SFX/attack0-sfx.mp3"),
	preload("res://audio/SFX/attack1-sfx.mp3"),
	preload("res://audio/SFX/attack2-sfx.mp3")
]
const SONS_DANO: Array[AudioStream] = [
	preload("res://audio/SFX/damage0-sfx.mp3"),
	preload("res://audio/SFX/damage1-sfx.mp3")
]
const SOM_MORTE: AudioStream = preload("res://audio/SFX/death-sfx.mp3")
const CENA_SPELL_CARD: PackedScene = preload("res://scenes/system/spell_card.tscn")
var jogador_sfx: AudioStreamPlayer

# Movimento
@export_group("Movimento")
@export var speed: float = 250.0
@export var run_multiplier: float = 2.5
@export var jump_velocity: float = -500.0
@export_range(0.1, 1.0, 0.05) var jump_release_velocity_ratio: float = 0.5
@export_range(0.0, 0.5, 0.01) var tempo_coyote: float = 0.12
@export var dash_brake_rate: float = 2000.0

@export_group("Resgate aéreo")
@export var margem_resgate_inferior: float = 150.0
@export var duracao_resgate_aereo: float = 3.0
@export var impulso_vertical_resgate: float = 450.0

# Vida
@export_group("Vida")
@export var vida_maxima: int = 5
var vida: int

# Dano e knockback
@export_group("Dano")
@export var tempo_invulnerabilidade: float = 1.5
@export var knockback_horizontal: float = 400.0
@export var knockback_vertical: float = 250.0
@export var knockback_friction: float = 1800.0

# Ataques
@export_group("Combate")
@export var dano_ataque: int = 1

@export_group("Frames de ataque")
@export var frames_attack_01: Array[int] = []
@export var frames_attack_02: Array[int] = []
@export var frames_attack_03: Array[int] = []
@export var frames_attack_air: Array[int] = []

@export_group("Hitbox")
var hitbox_offset_editor: Vector2

enum EstadoAnim {
	IDLE,
	WALK_S,
	WALK_L,
	WALK_E,
	JUMP_S,
	JUMP_L,
	JUMP_E,
	DASH_S,
	DASH_L,
	DASH_E,
	ATTACK_01,
	ATTACK_02,
	ATTACK_03,
	ATTACK_AIR,
	FALLING,
	HIT,
	SPELL_S,
	SPELL_L,
	SPELL_E
}

var estadoAnimacao = EstadoAnim.IDLE

var invulneravel: bool = false
var tempo_invulneravel: float = 0.0

var freando_dash: bool = false
var freando_no_ar: bool = false
var correndo_frame_anterior: bool = false
var tempo_coyote_restante: float = 0.0
var combo_pendente: bool = false
var alvos_atingidos: Array[Node] = []
var tempo_limite_acao: float = 0.0
var resgate_aereo_ativo: bool = false
var tempo_resgate_aereo: float = 0.0
var resgate_aereo_disponivel: bool = true
var invulneravel_antes_resgate: bool = false
var tempo_invulneravel_antes_resgate: float = 0.0
var morte_em_progresso: bool = false
var spell_card_ativa: bool = false
var spell_card_gravidade_ativa: bool = false
var tween_piscada: Tween
var controles_bloqueados: bool = false


func _ready() -> void:
	controles_bloqueados = false
	vida = vida_maxima
	jogador_sfx = AudioStreamPlayer.new()
	add_child(jogador_sfx)
	timer_alerta_vida_baixa.wait_time = 1.0
	timer_alerta_vida_baixa.timeout.connect(_tocar_alerta_vida_baixa)
	GameManager.vida_perdida.connect(_ao_perder_vida)
	GameManager.game_over.connect(_ao_game_over)
	GameManager.registrar_ponto_inicial(global_position)

	hitbox_offset_editor = hitbox_shape.position

	hitbox.add_to_group("player_hitbox")
	$Hurtbox.add_to_group("player_hurtbox")
	hitbox_shape.disabled = true
	hitbox.monitoring = false

	if not animReimu.frame_changed.is_connected(_atualizar_hitbox):
		animReimu.frame_changed.connect(_atualizar_hitbox)

	if not animReimu.animation_finished.is_connected(_on_sprite_animation_finished):
		animReimu.animation_finished.connect(_on_sprite_animation_finished)

	_atualizar_orientacao_hitbox()


func _physics_process(delta: float) -> void:
	if morte_em_progresso:
		velocity = Vector2.ZERO
		return

	if Input.is_action_just_pressed("spell") and not controles_bloqueados:
		_tentar_ativar_spell_card()
	if spell_card_ativa:
		velocity.x = 0.0
		if spell_card_gravidade_ativa:
			if not is_on_floor():
				velocity += get_gravity() * delta
			move_and_slide()
		else:
			velocity.y = 0.0
		return

	var currentAnim: String
	var direction = 0.0
	if not controles_bloqueados:
		direction = Input.get_axis("left", "right")
	var correndo = Input.is_action_pressed("run") and direction != 0 and not controles_bloqueados
	_atualizar_resgate_aereo(delta)
	_atualizar_watchdog_acao(delta)
	if not is_on_floor() and correndo_frame_anterior and not correndo:
		freando_no_ar = true
	correndo_frame_anterior = correndo
	if is_on_floor():
		freando_no_ar = false

	if is_on_floor():
		tempo_coyote_restante = tempo_coyote
	else:
		tempo_coyote_restante = maxf(tempo_coyote_restante - delta, 0.0)

	# Invulnerabilidade
	if invulneravel and not resgate_aereo_ativo:
		tempo_invulneravel -= delta

		if tempo_invulneravel <= 0:
			tempo_invulneravel = 0.0
			invulneravel = spell_card_ativa

	# Entrada de ataque
	if not resgate_aereo_ativo and Input.is_action_just_pressed("attack") and not controles_bloqueados:
		if estadoAnimacao in [EstadoAnim.ATTACK_01, EstadoAnim.ATTACK_02]:
			combo_pendente = true

		elif estadoAnimacao not in [
			EstadoAnim.ATTACK_01,
			EstadoAnim.ATTACK_02,
			EstadoAnim.ATTACK_03,
			EstadoAnim.ATTACK_AIR,
			EstadoAnim.HIT
		]:
			combo_pendente = false

			if is_on_floor():
				estadoAnimacao = EstadoAnim.ATTACK_01
				_armar_watchdog_acao("attack_01")
			else:
				estadoAnimacao = EstadoAnim.ATTACK_AIR
				_armar_watchdog_acao("attack_air")
			_tocar_som_variado(SONS_ATAQUE)
			alvos_atingidos.clear()

	# Estados de ação
	var atacando = estadoAnimacao in [
		EstadoAnim.ATTACK_01,
		EstadoAnim.ATTACK_02,
		EstadoAnim.ATTACK_03,
		EstadoAnim.ATTACK_AIR
	]

	var recebendo_hit = estadoAnimacao == EstadoAnim.HIT

	# Detecta o encerramento da corrida
	if not recebendo_hit and not atacando:
		if is_on_floor():
			if estadoAnimacao in [EstadoAnim.DASH_S, EstadoAnim.DASH_L]:
				if not correndo:
					estadoAnimacao = EstadoAnim.DASH_E
					freando_dash = true

	# Retoma a corrida durante a frenagem
	if correndo and (freando_dash or freando_no_ar) and not recebendo_hit:
		freando_dash = false
		freando_no_ar = false

		if not atacando:
			estadoAnimacao = EstadoAnim.DASH_S

	# Movimento horizontal
	var estado_do_dash = dash_brake_rate
	if resgate_aereo_ativo:
		velocity.x = -direction * speed
		velocity.y = -impulso_vertical_resgate
	elif recebendo_hit:
		velocity.x = move_toward(
			velocity.x,
			0.0,
			knockback_friction * delta
		)

	elif freando_dash or freando_no_ar:
		var velocidade_alvo = 0.0
		var taxa_frenagem = estado_do_dash

		if freando_no_ar:
			taxa_frenagem *= 0.5

		if direction != 0 and signf(velocity.x) == signf(-direction):
			velocidade_alvo = -direction * speed

		velocity.x = move_toward(
			velocity.x,
			velocidade_alvo,
			taxa_frenagem * delta
		)

		if is_zero_approx(velocity.x) or is_equal_approx(velocity.x, velocidade_alvo):
			velocity.x = velocidade_alvo
			if freando_dash:
				freando_dash = false
			else:
				freando_no_ar = false

	else:
		var velocidade_atual = speed

		if correndo:
			velocidade_atual *= run_multiplier

		velocity.x = -direction * velocidade_atual

	# Orientação
	if direction != 0 and not freando_dash and not recebendo_hit:
		animReimu.flip_h = direction > 0
		_atualizar_orientacao_hitbox()

	# Gravidade
	if not is_on_floor() and not resgate_aereo_ativo:
		velocity += get_gravity() * delta
	elif velocity.y > 0:
		velocity.y = 0

	# Pulo
	if not resgate_aereo_ativo and not recebendo_hit:
		if Input.is_action_just_pressed("jump") and (
			is_on_floor() or tempo_coyote_restante > 0.0
		) and not controles_bloqueados:
			if atacando:
				combo_pendente = false
				tempo_limite_acao = 0.0
				alvos_atingidos.clear()	
				_desativar_hitbox()

			velocity.y = jump_velocity
			tempo_coyote_restante = 0.0
			estadoAnimacao = EstadoAnim.JUMP_S

	if not resgate_aereo_ativo and Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_release_velocity_ratio

	move_and_slide()
	if is_on_floor():
		resgate_aereo_disponivel = true
	_verificar_alvos_atingidos()
	_verificar_inicio_resgate_aereo()

	# Atualização dos estados de movimento
	if not resgate_aereo_ativo and not atacando and not recebendo_hit:
		if not is_on_floor():
			var estados_chao = [
				EstadoAnim.IDLE,
				EstadoAnim.WALK_S,
				EstadoAnim.WALK_L,
				EstadoAnim.WALK_E,
				EstadoAnim.DASH_S,
				EstadoAnim.DASH_L,
				EstadoAnim.DASH_E
			]

			if velocity.y >= 0:
				if estadoAnimacao in estados_chao + [EstadoAnim.JUMP_S, EstadoAnim.JUMP_L]:
					estadoAnimacao = EstadoAnim.JUMP_E
			elif estadoAnimacao in estados_chao:
				estadoAnimacao = EstadoAnim.FALLING

		else:
			if estadoAnimacao in [
				EstadoAnim.JUMP_S,
				EstadoAnim.JUMP_L,
				EstadoAnim.JUMP_E,
				EstadoAnim.FALLING
			]:
				freando_dash = false

				if correndo:
					estadoAnimacao = EstadoAnim.DASH_S
				elif direction != 0:
					estadoAnimacao = EstadoAnim.WALK_S
				else:
					estadoAnimacao = EstadoAnim.IDLE

			elif estadoAnimacao == EstadoAnim.DASH_E:
				pass

			elif correndo:
				if estadoAnimacao not in [EstadoAnim.DASH_S, EstadoAnim.DASH_L]:
					estadoAnimacao = EstadoAnim.DASH_S

			elif estadoAnimacao in [EstadoAnim.DASH_S, EstadoAnim.DASH_L]:
				estadoAnimacao = EstadoAnim.DASH_E
				freando_dash = true

			elif not freando_dash:
				if direction != 0:
					if estadoAnimacao in [EstadoAnim.IDLE, EstadoAnim.WALK_E]:
						estadoAnimacao = EstadoAnim.WALK_S
				else:
					if estadoAnimacao in [EstadoAnim.WALK_S, EstadoAnim.WALK_L]:
						estadoAnimacao = EstadoAnim.WALK_E

	# Seleção da animação
	match estadoAnimacao:
		EstadoAnim.IDLE:
			currentAnim = "idle"
		EstadoAnim.WALK_S:
			currentAnim = "walk_s"
		EstadoAnim.WALK_L:
			currentAnim = "walk_l"
		EstadoAnim.WALK_E:
			currentAnim = "walk_e"
		EstadoAnim.JUMP_S:
			currentAnim = "jump_s"
		EstadoAnim.JUMP_L:
			currentAnim = "jump_l"
		EstadoAnim.JUMP_E:
			currentAnim = "jump_e"
		EstadoAnim.FALLING:
			currentAnim = "falling"
		EstadoAnim.DASH_S:
			currentAnim = "dash_s"
		EstadoAnim.DASH_L:
			currentAnim = "dash_l"
		EstadoAnim.DASH_E:
			currentAnim = "dash_e"
		EstadoAnim.ATTACK_01:
			currentAnim = "attack_01"
		EstadoAnim.ATTACK_02:
			currentAnim = "attack_02"
		EstadoAnim.ATTACK_03:
			currentAnim = "attack_03"
		EstadoAnim.ATTACK_AIR:
			currentAnim = "attack_air"
		EstadoAnim.HIT:
			currentAnim = "hit"

	if animReimu.animation != currentAnim:
		animReimu.play(currentAnim)
		_atualizar_hitbox()

func curar(quantidade: int) -> bool:
	if quantidade <= 0 or vida >= vida_maxima:
		return false

	var vida_anterior := vida
	vida = mini(vida + quantidade, vida_maxima)

	vida_atualizada.emit(vida, vida_maxima)
	_atualizar_alerta_vida_baixa()

	return vida > vida_anterior

# Recebe dano de inimigos
func receber_dano(dano: int, origem: Vector2) -> bool:
	if morte_em_progresso or invulneravel or resgate_aereo_ativo or vida <= 0:
		return false

	_tocar_som_variado(SONS_DANO)
	vida = maxi(0, vida - dano)
	vida_atualizada.emit(vida, vida_maxima)
	_atualizar_alerta_vida_baixa()

	if vida <= 0:
		GameManager.perder_vida()
		return true

	invulneravel = true
	tempo_invulneravel = tempo_invulnerabilidade

	combo_pendente = false
	freando_dash = false

	_desativar_hitbox()

	var direcao_knockback = signf(global_position.x - origem.x)

	if is_zero_approx(direcao_knockback):
		direcao_knockback = -1.0 if animReimu.flip_h else 1.0

	velocity.x = direcao_knockback * knockback_horizontal
	velocity.y = -knockback_vertical

	estadoAnimacao = EstadoAnim.HIT
	_armar_watchdog_acao("hit")

	return true


func _tentar_ativar_spell_card() -> void:
	if morte_em_progresso or vida <= 0 or resgate_aereo_ativo or spell_card_ativa:
		return
	if not GameManager.consumir_bomba():
		return
	var spell_card := CENA_SPELL_CARD.instantiate() as SpellCard
	spell_card_gravidade_ativa = false
	invulneravel = true
	tempo_invulneravel = maxf(
		tempo_invulneravel,
		spell_card.duracao_execucao + 3.0
	)
	spell_card.concluida.connect(_ao_spell_card_concluida)
	var cena_atual := get_tree().current_scene
	if cena_atual == null:
		cena_atual = get_tree().root
	spell_card_ativa = true
	estadoAnimacao = EstadoAnim.SPELL_S
	animReimu.play("spell_s")
	_desativar_hitbox()
	cena_atual.add_child(spell_card)
	spell_card.global_position = global_position


func _ao_spell_card_concluida() -> void:
	estadoAnimacao = EstadoAnim.IDLE
	spell_card_ativa = false
	invulneravel = true
	tempo_invulneravel = maxf(tempo_invulneravel, 3.0)


func _limite_inferior_resgate() -> float:
	return float(camera_jogador.limit_bottom) + margem_resgate_inferior


func _verificar_inicio_resgate_aereo() -> void:
	if resgate_aereo_ativo or is_on_floor():
		return
	if global_position.y <= _limite_inferior_resgate():
		return
	if not resgate_aereo_disponivel:
		GameManager.perder_vida()
		return
	resgate_aereo_ativo = true
	resgate_aereo_disponivel = false
	tempo_resgate_aereo = duracao_resgate_aereo
	invulneravel_antes_resgate = invulneravel
	tempo_invulneravel_antes_resgate = tempo_invulneravel
	invulneravel = true
	combo_pendente = false
	tempo_limite_acao = 0.0
	estadoAnimacao = EstadoAnim.FALLING
	_desativar_hitbox()


func _atualizar_resgate_aereo(delta: float) -> void:
	if not resgate_aereo_ativo:
		return
	tempo_resgate_aereo -= delta
	if tempo_resgate_aereo > 0.0:
		return

	resgate_aereo_ativo = false
	tempo_resgate_aereo = 0.0
	invulneravel = invulneravel_antes_resgate or spell_card_ativa or tempo_invulneravel > 0.0
	tempo_invulneravel = maxf(tempo_invulneravel_antes_resgate, tempo_invulneravel)


func _atualizar_alerta_vida_baixa() -> void:
	var vida_baixa = vida * 100 <= vida_maxima * 20 and vida > 0
	if vida_baixa and timer_alerta_vida_baixa.is_stopped():
		_tocar_alerta_vida_baixa()
		timer_alerta_vida_baixa.start()
	elif not vida_baixa:
		timer_alerta_vida_baixa.stop()
		alerta_vida_baixa.stop()


func _tocar_alerta_vida_baixa() -> void:
	alerta_vida_baixa.play()


func _tocar_som_variado(sons: Array[AudioStream]) -> void:
	if sons.is_empty():
		return
	jogador_sfx.stream = sons.pick_random()
	jogador_sfx.volume_db = -5
	jogador_sfx.play()


# Atualiza a orientação da hitbox
func _atualizar_orientacao_hitbox() -> void:
	if animReimu.flip_h:
		hitbox_shape.position = Vector2(
			-hitbox_offset_editor.x,
			hitbox_offset_editor.y
		)
	else:
		hitbox_shape.position = hitbox_offset_editor


# Ativa a hitbox somente nos frames de impacto
func _atualizar_hitbox() -> void:
	if not is_instance_valid(hitbox_shape):
		return

	var frames_ativos: Array[int] = []

	match animReimu.animation:
		"attack_01":
			if estadoAnimacao == EstadoAnim.ATTACK_01:
				frames_ativos = frames_attack_01

		"attack_02":
			if estadoAnimacao == EstadoAnim.ATTACK_02:
				frames_ativos = frames_attack_02

		"attack_03":
			if estadoAnimacao == EstadoAnim.ATTACK_03:
				frames_ativos = frames_attack_03

		"attack_air":
			if estadoAnimacao == EstadoAnim.ATTACK_AIR:
				frames_ativos = frames_attack_air

	var frame_ativo = animReimu.frame in frames_ativos

	hitbox_shape.set_deferred("disabled", not frame_ativo)
	hitbox.set_deferred("monitoring", frame_ativo)


func _desativar_hitbox() -> void:
	hitbox_shape.set_deferred("disabled", true)
	hitbox.set_deferred("monitoring", false)


# Confere os hurtboxes continuamente durante os frames ativos. O sinal
# area_entered sozinho pode não disparar se a área já estiver sobreposta
# quando monitoring é reativado.
func _verificar_alvos_atingidos() -> void:
	if not hitbox.monitoring or hitbox_shape.disabled:
		return

	for area in hitbox.get_overlapping_areas():
		var alvo := area.get_parent()
		if is_instance_valid(alvo) and alvo.is_in_group("enemies"):
			registrar_acerto(alvo)


func registrar_acerto(alvo: Node) -> void:
	if not is_instance_valid(alvo) or not alvo.is_in_group("enemies"):
		return
	if alvo in alvos_atingidos:
		return
	if not alvo.has_method("receber_dano"):
		return

	alvos_atingidos.append(alvo)
	var dano = dano_ataque + floori(GameManager.poder + 0.00001) + GameManager.ofudas
	alvo.receber_dano(dano, global_position, self)


# Define o estado após uma ação terminar
func _finalizar_acao() -> void:
	tempo_limite_acao = 0.0
	var direction = Input.get_axis("left", "right")
	var correndo = Input.is_action_pressed("run") and direction != 0

	if not is_on_floor():
		if velocity.y < 0:
			estadoAnimacao = EstadoAnim.JUMP_L
		else:
			estadoAnimacao = EstadoAnim.FALLING

	elif freando_dash:
		estadoAnimacao = EstadoAnim.DASH_E

	elif correndo:
		estadoAnimacao = EstadoAnim.DASH_S

	elif direction != 0:
		estadoAnimacao = EstadoAnim.WALK_S

	else:
		estadoAnimacao = EstadoAnim.IDLE


# Eventos de fim de animação
func _on_sprite_animation_finished() -> void:
	var direction = Input.get_axis("left", "right")
	var correndo = Input.is_action_pressed("run") and direction != 0

	match animReimu.animation:
		"walk_s":
			if estadoAnimacao == EstadoAnim.WALK_S:
				if direction != 0 and is_on_floor():
					estadoAnimacao = EstadoAnim.WALK_L
				else:
					estadoAnimacao = EstadoAnim.WALK_E

		"walk_e":
			if estadoAnimacao == EstadoAnim.WALK_E:
				estadoAnimacao = EstadoAnim.IDLE

		"dash_s":
			if estadoAnimacao == EstadoAnim.DASH_S:
				if correndo and is_on_floor():
					estadoAnimacao = EstadoAnim.DASH_L
				else:
					estadoAnimacao = EstadoAnim.DASH_E
					freando_dash = true

		"dash_e":
			if estadoAnimacao == EstadoAnim.DASH_E:
				if correndo and is_on_floor():
					estadoAnimacao = EstadoAnim.DASH_S
					freando_dash = false
				elif direction != 0 and is_on_floor():
					estadoAnimacao = EstadoAnim.WALK_S
				else:
					estadoAnimacao = EstadoAnim.IDLE

		"jump_s":
			if estadoAnimacao == EstadoAnim.JUMP_S:
				if velocity.y < 0:
					estadoAnimacao = EstadoAnim.JUMP_L
				else:
					estadoAnimacao = EstadoAnim.JUMP_E

		"jump_e":
			if estadoAnimacao == EstadoAnim.JUMP_E:
				if not is_on_floor():
					estadoAnimacao = EstadoAnim.FALLING

		"attack_01":
			if estadoAnimacao == EstadoAnim.ATTACK_01:
				if combo_pendente:
					combo_pendente = false
					alvos_atingidos.clear()
					estadoAnimacao = EstadoAnim.ATTACK_02
					_armar_watchdog_acao("attack_02")
					_tocar_som_variado(SONS_ATAQUE)
				else:
					_finalizar_acao()

		"attack_02":
			if estadoAnimacao == EstadoAnim.ATTACK_02:
				if combo_pendente:
					combo_pendente = false
					alvos_atingidos.clear()
					estadoAnimacao = EstadoAnim.ATTACK_03
					_armar_watchdog_acao("attack_03")
					_tocar_som_variado(SONS_ATAQUE)
				else:
					_finalizar_acao()

		"attack_03":
			if estadoAnimacao == EstadoAnim.ATTACK_03:
				_finalizar_acao()

		"attack_air":
			if estadoAnimacao == EstadoAnim.ATTACK_AIR:
				_finalizar_acao()

		"hit":
			if estadoAnimacao == EstadoAnim.HIT:
				_finalizar_acao()

	_desativar_hitbox()


func _armar_watchdog_acao(nome_animacao: String) -> void:
	if not animReimu.sprite_frames.has_animation(nome_animacao):
		tempo_limite_acao = 0.5
		return

	var velocidade_animacao := (
		animReimu.sprite_frames.get_animation_speed(nome_animacao)
		* absf(animReimu.speed_scale)
	)
	if velocidade_animacao <= 0.0:
		tempo_limite_acao = 0.5
		return

	var duracao := 0.0
	for frame in animReimu.sprite_frames.get_frame_count(nome_animacao):
		duracao += animReimu.sprite_frames.get_frame_duration(nome_animacao, frame)
	tempo_limite_acao = duracao / velocidade_animacao + 0.5


func _atualizar_watchdog_acao(delta: float) -> void:
	if tempo_limite_acao <= 0.0:
		return

	tempo_limite_acao -= delta
	if tempo_limite_acao > 0.0:
		return

	# Recupera o estado caso animation_finished não seja emitido por algum motivo.
	match estadoAnimacao:
		EstadoAnim.ATTACK_01:
			if combo_pendente:
				combo_pendente = false
				alvos_atingidos.clear()
				estadoAnimacao = EstadoAnim.ATTACK_02
				_armar_watchdog_acao("attack_02")
				_tocar_som_variado(SONS_ATAQUE)
			else:
				_finalizar_acao()
		EstadoAnim.ATTACK_02:
			if combo_pendente:
				combo_pendente = false
				alvos_atingidos.clear()
				estadoAnimacao = EstadoAnim.ATTACK_03
				_armar_watchdog_acao("attack_03")
				_tocar_som_variado(SONS_ATAQUE)
			else:
				_finalizar_acao()
		EstadoAnim.ATTACK_03, EstadoAnim.ATTACK_AIR, EstadoAnim.HIT:
			_finalizar_acao()

func _ao_perder_vida() -> void:
	if morte_em_progresso:
		return
	morte_em_progresso = true
	controles_bloqueados = true
	velocity = Vector2.ZERO
	combo_pendente = false
	tempo_limite_acao = 0.0
	tempo_resgate_aereo = 0.0
	resgate_aereo_ativo = false
	resgate_aereo_disponivel = false
	invulneravel = true
	freando_dash = false
	freando_no_ar = false
	alvos_atingidos.clear()
	_desativar_hitbox()
	timer_alerta_vida_baixa.stop()
	alerta_vida_baixa.stop()
	jogador_sfx.stream = SOM_MORTE
	jogador_sfx.play()
	animReimu.stop()
	modulate.a = 0.0
	await get_tree().create_timer(1.5).timeout
	global_position = GameManager.obter_ponto_respawn()
	controles_bloqueados = false
	resgate_aereo_disponivel = true
	velocity = Vector2.ZERO
	vida = vida_maxima
	vida_atualizada.emit(vida, vida_maxima)
	_atualizar_alerta_vida_baixa()
	morte_em_progresso = false
	invulneravel = true
	tempo_invulneravel = maxf(tempo_invulneravel, 2.0)
	estadoAnimacao = EstadoAnim.IDLE
	modulate.a = 1.0
	tween_piscada = create_tween().set_loops()
	tween_piscada.tween_property(self, "modulate:a", 0.4, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_piscada.tween_property(self, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(2.0).timeout
	if is_instance_valid(tween_piscada):
		tween_piscada.kill()
	tween_piscada = null
	modulate.a = 1.0
	if tempo_invulneravel <= 0.0 and not spell_card_ativa:
		invulneravel = false
		tempo_invulneravel = 0.0
	else:
		invulneravel = true

func _ao_game_over() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/game_over.tscn")
