extends CharacterBody2D
## Luna — movimentação precisa estilo Celeste + sistema de armas.
## 25 animações carregadas por tabela (contagem/FPS/loop), mecânicas:
## andar (Ctrl), correr, pular/cair/pousar, dash com rastro, agachar,
## escalar escada, nadar, combo soco/soco/chute (clique desarmada ou
## F armada), pistola de baú (teclas 1/2, clique atira no mouse,
## R recarrega), defender/parry (botão direito), hurt, stun,
## death/revive, interagir (E) e vitória. Sem magia/mana (15/12/2026).

signal died
signal victory_started
signal interacted(node)
signal notify(text)

const SPEED := 340.0
const WALK_SPEED := 140.0
const CROUCH_SPEED := 110.0
const BLOCK_SPEED := 90.0
const CLIMB_SPEED := 175.0
const SWIM_SPEED := 205.0
const ACCELERATION := 2600.0
const DECELERATION := 3000.0
const AIR_ACCELERATION := 1800.0
const JUMP_VELOCITY := -720.0
const JUMP_CUT_MULTIPLIER := 0.45
const GRAVITY_RISE := 1600.0
const GRAVITY_FALL := 2400.0
const MAX_FALL_SPEED := 980.0
const COYOTE_TIME := 0.10
const JUMP_BUFFER_TIME := 0.10
const DASH_SPEED := 720.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.45

const MAX_HEALTH := 100
# Pistola (primeira arma; drops em baús, decisão do Maycon 15/12/2026).
const PISTOL_DAMAGE := 15  # zumbi de 30 HP = 2 tiros
const MAG_SIZE := 12
const UNLOCK_RESERVE := 24  # reserva ao desbloquear no baú
const AMMO_CHEST_AMOUNT := 24
const FIRE_COOLDOWN := 0.25  # semiautomático: segurar não metralha
const BULLET_SPEED := 1600.0
const INVINCIBLE_TIME := 0.8
const RELOAD_TIME := 1.2  # recarga da pistola (cancela com dano/dash)
const PARRY_WINDOW := 0.18
const BLOCK_DAMAGE_FACTOR := 0.30  # defender reduz 70% do dano
const STUN_TIME := 1.2
const STUN_DAMAGE := 25  # dano único >= 25 atordoa (zumbi causa 10: não)
const STUN_FALL_DISTANCE := 420.0  # ou queda livre maior que 420px
const LAND_TIME := 0.35
const INTERACT_TIME := 0.80
const INTERACT_ESSENCE := 5
const VICTORY_TIME := 2.0

# Combo soco -> soco -> chute (clique esquerdo, sem mana).
const COMBO_DAMAGE := [8, 8, 14]
const COMBO_KNOCKBACK := [1.1, 1.1, 2.4]
const COMBO_RANGE := [118.0, 118.0, 138.0]
const ATTACK_DURATION := 0.50  # 30 quadros a 60fps
const ATTACK_IMPACT_TIME := 0.18
const COMBO_WINDOW := 0.55
const MELEE_HEIGHT := 118.0

# Tabela de animações do pacote da Luna feito pelo ChatGPT (15/12/2026):
# nome -> [quadros, loop, duração de cada pose em quadros de render a 60fps].
# block/crouch são one-shot e o código repete o trecho de
# sustentação (poses 2-3) enquanto a tecla estiver segurada.
const ANIMATIONS := {
	"idle": [6, true, [10.0, 10.0, 10.0, 10.0, 10.0, 10.0]],
	"walk": [8, true, [7.0, 7.0, 7.0, 7.0, 7.0, 7.0, 7.0, 7.0]],
	"run": [8, true, [4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0]],
	"jump": [4, false, [4.0, 7.0, 9.0, 12.0]],
	"fall": [4, false, [5.0, 7.0, 9.0, 11.0]],
	"land": [4, false, [4.0, 5.0, 6.0, 6.0]],
	"dash": [4, false, [4.0, 5.0, 8.0, 7.0]],
	"crouch": [4, false, [4.0, 5.0, 10.0, 11.0]],
	"crouch_walk": [4, true, [15.0, 15.0, 15.0, 15.0]],
	"climb": [4, true, [15.0, 15.0, 15.0, 15.0]],
	"swim": [4, true, [15.0, 15.0, 15.0, 15.0]],
	"punch": [6, false, [5.0, 5.0, 3.0, 3.0, 6.0, 8.0]],
	"kick": [6, false, [5.0, 5.0, 5.0, 3.0, 5.0, 7.0]],
	"cast": [4, false, [3.0, 3.0, 3.0, 3.0]],
	"shoot": [4, false, [3.0, 3.0, 3.0, 3.0]],
	"charge": [4, false, [9.0, 9.0, 21.0, 21.0]],
	"reload": [4, false, [6.0, 7.0, 10.0, 7.0]],
	"block": [4, false, [4.0, 5.0, 10.0, 11.0]],
	"parry": [4, false, [3.0, 4.0, 4.0, 7.0]],
	"hurt": [4, false, [3.0, 8.0, 10.0, 11.0]],
	"stun": [4, true, [14.0, 14.0, 14.0, 14.0]],
	"death": [4, false, [9.0, 12.0, 15.0, 24.0]],
	"revive": [4, false, [10.0, 15.0, 17.0, 18.0]],
	"interact": [4, false, [9.0, 12.0, 15.0, 12.0]],
	"victory": [4, false, [15.0, 25.0, 50.0, 30.0]],
}

# Mão da frente (a que segura a pistola) em coordenadas do sprite
# 512x448, por animação/quadro, conferida em zoom na arte do pacote.
# A arma é ancorada aqui (não numa posição fixa), então acompanha o
# punho no idle/walk/run/shoot/reload sem flutuar.
const HAND_ANCHORS := {
	"idle": [Vector2(326, 128), Vector2(324, 134), Vector2(322, 146),
		Vector2(324, 140), Vector2(326, 132), Vector2(326, 126)],
	"walk": [Vector2(356, 182), Vector2(338, 190), Vector2(326, 214),
		Vector2(340, 186), Vector2(348, 182), Vector2(340, 190),
		Vector2(328, 216), Vector2(352, 184)],
	"run": [Vector2(334, 158), Vector2(340, 148), Vector2(350, 140),
		Vector2(348, 146), Vector2(338, 142), Vector2(340, 148),
		Vector2(352, 140), Vector2(356, 138)],
	"shoot": [Vector2(312, 140), Vector2(364, 132), Vector2(318, 136),
		Vector2(302, 190)],
	"reload": [Vector2(272, 222), Vector2(296, 136), Vector2(298, 136),
		Vector2(272, 222)],
	"jump": [Vector2(305, 232), Vector2(312, 190), Vector2(340, 150),
		Vector2(340, 145)],
	"fall": [Vector2(335, 140), Vector2(340, 175), Vector2(350, 200),
		Vector2(355, 220)],
	"land": [Vector2(340, 215), Vector2(345, 215), Vector2(340, 205),
		Vector2(330, 145)],
	"dash": [Vector2(305, 232), Vector2(345, 180), Vector2(350, 150),
		Vector2(355, 225)],
	"crouch": [Vector2(340, 258), Vector2(335, 275), Vector2(330, 290),
		Vector2(330, 295)],
	"crouch_walk": [Vector2(335, 282), Vector2(330, 288),
		Vector2(335, 282), Vector2(330, 288)],
}
# Ângulo do cano abaixado (graus abaixo da horizontal) por animação:
# equipada sem mirar, a arma fica na mão em posição natural de porte,
# não apontando para frente o tempo todo.
const CARRY_ANGLE := {
	"idle": 38.0, "walk": 64.0, "run": 28.0, "jump": 35.0,
	"fall": 40.0, "land": 45.0, "dash": 22.0, "crouch": 48.0,
	"crouch_walk": 52.0, "reload": 58.0,
}
const AIM_LIMIT_RAD := 0.96  # mira ±55° da horizontal (braço estendido)
const AIM_HOLD_TIME := 0.65  # segura a pose de mira após atirar

const BulletScript := preload("res://scripts/bullet.gd")
const PistolScript := preload("res://scripts/pistol.gd")
const CasingScript := preload("res://scripts/casing.gd")

var health := MAX_HEALTH
var essence := 0
# Armas: começa desarmada; pistola desbloqueia no baú.
var has_pistol := false
var current_weapon := 0  # 0 = desarmada, 1 = pistola
var ammo_mag := 0
var ammo_reserve := 0
var aim_override := Vector2.ZERO  # testes/vídeo: direção fixa de mira
var facing := 1
var dead := false

# Regiões da fase (main.gd confirma os mesmos valores).
var ladder_rect := Rect2(596, 520, 48, 120)  # centro x=620, topo 520, chão 640
var water_rect := Rect2(1305, 652, 140, 208)  # piscina no buraco x1300-1450

# Estados/mecânicas (expostos para testes).
var crouching := false
var climbing := false
var in_water := false
var submerged := false
var blocking := false
var parry_window_timer := 0.0
var stun_timer := 0.0
var revive_timer := 0.0
var hurt_timer := 0.0
var land_timer := 0.0
var reload_timer := 0.0
var interact_timer := 0.0
var victory_timer := 0.0
var last_bullet: Node2D = null
var last_shot_damage := 0
var shots_fired := 0
var dry_fires := 0

var fire_timer := 0.0
var attack_timer := 0.0
var attack_elapsed := 0.0
var combo_index := 0
var combo_window_timer := 0.0
var attack_buffered := false
var attack_hit_done := true
var invincible_timer := 0.0

var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var dash_timer := 0.0
var dash_cooldown_timer := 0.0
var _was_on_floor := false
var _squash := 0.0
var _air_peak_y := 0.0
var _shoot_anim_timer := 0.0
var _aim_hold_timer := 0.0
var _parry_timer := 0.0
var _reload_pending := false
var _dry_msg_timer := 0.0
var _interact_pending := false
var _pending_chest: Node = null
var _ghost_timer := 0.0
var _water_exit_cooldown := 0.0
var _was_blocking := false
var _can_cut_jump := false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _capsule: CapsuleShape2D
var _stars: CPUParticles2D
var pistol: Node2D  # overlay da pistola ancorado na mão


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	# Duplica a cápsula para agachar sem mexer no recurso da cena.
	_capsule = (collision_shape.shape as CapsuleShape2D).duplicate()
	collision_shape.shape = _capsule
	_build_sprite_frames()
	_build_particles()
	_build_pistol()
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.play("idle")
	_air_peak_y = global_position.y


func _build_sprite_frames() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim_name in ANIMATIONS:
		var spec: Array = ANIMATIONS[anim_name]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, 60.0)
		frames.set_animation_loop(anim_name, bool(spec[1]))
		var holds: Array = spec[2]
		for i in int(spec[0]):
			frames.add_frame(anim_name,
				load("res://assets/sprites/luna_%s_%d.png" % [anim_name, i]),
				float(holds[i]))
	sprite.sprite_frames = frames


func _build_particles() -> void:
	_stars = CPUParticles2D.new()
	_stars.name = "StunStars"
	_stars.position = Vector2(0, -192)
	_stars.z_index = 6
	_stars.amount = 14
	_stars.lifetime = 0.7
	_stars.direction = Vector2(0, -1)
	_stars.spread = 180.0
	_stars.initial_velocity_min = 25.0
	_stars.initial_velocity_max = 70.0
	_stars.gravity = Vector2.ZERO
	_stars.scale_amount_min = 2.0
	_stars.scale_amount_max = 4.0
	_stars.color = Color(1.0, 0.9, 0.35)
	_stars.emitting = false
	add_child(_stars)



func _build_pistol() -> void:
	pistol = Node2D.new()
	pistol.name = "Pistol"
	pistol.set_script(PistolScript)
	pistol.z_index = 5
	pistol.visible = false
	add_child(pistol)


func _on_animation_finished() -> void:
	# Sustentação: repete só o trecho final enquanto segura a tecla.
	if sprite.animation == "block" and blocking:
		sprite.play("block")
		sprite.frame = 2
	elif sprite.animation == "crouch" and crouching:
		sprite.play("crouch")
		sprite.frame = 2


func _control_locked() -> bool:
	return dead or revive_timer > 0.0 or stun_timer > 0.0 \
		or victory_timer > 0.0 or interact_timer > 0.0


func _physics_process(delta: float) -> void:
	_update_environment(delta)
	_update_timers(delta)

	var locked := _control_locked()
	var direction := 0.0
	if not locked and not climbing:
		direction = Input.get_axis("move_left", "move_right")
	if direction != 0.0 and not blocking:
		facing = 1 if direction > 0.0 else -1
		sprite.flip_h = facing < 0
	if current_weapon == 1 and direction == 0.0 and not blocking \
			and dash_timer <= 0.0 and not climbing and not in_water:
		# Armada e parada: vira para a direção da mira.
		var aim_x := _aim_direction().x
		if absf(aim_x) > 0.2:
			facing = 1 if aim_x > 0.0 else -1
			sprite.flip_h = facing < 0

	if is_on_floor() and not climbing and not in_water:
		coyote_timer = COYOTE_TIME
	else:
		coyote_timer -= delta

	_handle_inputs(direction, locked)
	_update_blocking(locked)
	_update_crouch(locked)

	var fall_speed := velocity.y
	if climbing:
		_climb_move(delta)
	elif in_water and not dead:
		_swim_move(delta, direction, locked)
	elif dash_timer > 0.0:
		dash_timer -= delta
		velocity.x = float(facing) * DASH_SPEED
		velocity.y = 0.0
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.025
			_spawn_ghost()
	else:
		_normal_move(delta, direction, locked)

	move_and_slide()
	_handle_landing(fall_speed)
	_update_animation(direction)
	_update_sprite_motion(delta)
	_update_modulate()
	_stars.emitting = stun_timer > 0.0
	_update_pistol_visual()


# ---------------- ambiente: escada e água ----------------

func _near_ladder() -> bool:
	var cx := ladder_rect.get_center().x
	return absf(global_position.x - cx) <= 42.0 \
		and global_position.y >= ladder_rect.position.y - 8.0 \
		and global_position.y <= ladder_rect.position.y + ladder_rect.size.y + 8.0


func _update_environment(delta: float) -> void:
	_water_exit_cooldown -= delta
	var center := global_position + Vector2(0, -42)
	if not in_water and _water_exit_cooldown <= 0.0 and not climbing:
		if center.x >= water_rect.position.x and center.x <= water_rect.position.x + water_rect.size.x \
				and global_position.y > water_rect.position.y + 24.0 \
				and center.y < water_rect.position.y + water_rect.size.y:
			in_water = true
			velocity.y *= 0.35
			_cancel_attack()
			_cancel_reload()
			_spawn_splash()
	elif in_water:
		if center.x < water_rect.position.x - 18.0 \
				or center.x > water_rect.position.x + water_rect.size.x + 18.0 \
				or center.y < water_rect.position.y - 52.0:
			in_water = false
			_water_exit_cooldown = 0.25
	submerged = in_water and center.y > water_rect.position.y + 30.0


func _set_climbing(value: bool) -> void:
	climbing = value
	# Na escada ela passa na frente da plataforma (sem colisão com o
	# mundo); ao sair, a colisão volta e ela pousa no topo/chão.
	collision_mask = 0 if value else 1
	if value:
		velocity = Vector2.ZERO
		_cancel_attack()
		_cancel_reload()


func _climb_move(delta: float) -> void:
	var axis := Input.get_axis("move_up", "move_down")
	if _control_locked():
		axis = 0.0
	var top := ladder_rect.position.y
	var bottom := ladder_rect.position.y + ladder_rect.size.y
	global_position.x = move_toward(global_position.x, ladder_rect.get_center().x, 260.0 * delta)
	velocity.x = 0.0
	velocity.y = axis * CLIMB_SPEED
	# Saídas: topo (pousa na plataforma) e chão.
	if axis < 0.0 and global_position.y + velocity.y * delta <= top:
		global_position.y = top
		velocity = Vector2.ZERO
		_set_climbing(false)
	elif axis > 0.0 and global_position.y + velocity.y * delta >= bottom:
		global_position.y = bottom
		velocity = Vector2.ZERO
		_set_climbing(false)


func _swim_move(delta: float, direction: float, locked: bool) -> void:
	var axis := 0.0 if locked else Input.get_axis("move_up", "move_down")
	velocity.x = move_toward(velocity.x, direction * SWIM_SPEED, 900.0 * delta)
	var target_y := axis * 215.0
	if axis == 0.0:
		# Flutua devagar até perto da superfície e fica boiando.
		var center_y := global_position.y - 42.0
		target_y = -55.0 if center_y > water_rect.position.y + 36.0 else 0.0
	velocity.y = move_toward(velocity.y, target_y, 760.0 * delta)
	velocity.y = clampf(velocity.y, -260.0, 260.0)


func _normal_move(delta: float, direction: float, locked: bool) -> void:
	var speed_cap := SPEED
	if crouching:
		speed_cap = CROUCH_SPEED
	elif blocking:
		speed_cap = BLOCK_SPEED
	elif reload_timer > 0.0:
		speed_cap = 170.0  # recarregando anda devagar
	elif Input.is_action_pressed("walk"):
		speed_cap = WALK_SPEED
	elif land_timer > 0.0:
		speed_cap = 170.0
	var accel := ACCELERATION if is_on_floor() else AIR_ACCELERATION
	if attack_timer > 0.0 and is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, DECELERATION * 0.55 * delta)
	elif direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * speed_cap, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, DECELERATION * delta)

	if not is_on_floor():
		var gravity := GRAVITY_RISE if velocity.y < 0.0 else GRAVITY_FALL
		if dead and in_water:
			gravity *= 0.25
		velocity.y = minf(velocity.y + gravity * delta, MAX_FALL_SPEED)
		_air_peak_y = minf(_air_peak_y, global_position.y)
	else:
		_air_peak_y = global_position.y

	# Pulo com coyote + buffer (preservado).
	if not locked and jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		_cancel_attack()
		land_timer = 0.0
		velocity.y = JUMP_VELOCITY
		_can_cut_jump = true
		_squash = -0.18
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
	# Altura variável: soltar o botão corta o pulo.
	if Input.is_action_just_released("jump") and velocity.y < 0.0 \
			and _can_cut_jump and not in_water:
		velocity.y *= JUMP_CUT_MULTIPLIER
		_can_cut_jump = false
	if velocity.y >= 0.0:
		_can_cut_jump = false


func _handle_landing(fall_speed: float) -> void:
	if is_on_floor() and not _was_on_floor and not climbing and not in_water:
		var fall_distance := global_position.y - _air_peak_y
		if fall_speed > 260.0:
			_squash = clampf(fall_speed / 1400.0, 0.12, 0.3)
		if not dead and fall_distance > STUN_FALL_DISTANCE and fall_speed > 700.0:
			_apply_stun()
		elif not dead and fall_speed > 500.0:
			land_timer = LAND_TIME
			sprite.play("land")
	_was_on_floor = is_on_floor()


# ---------------- inputs ----------------

func _handle_inputs(direction: float, locked: bool) -> void:
	# Pulo / escada / água: W/↑ perto da escada escala e na água sobe;
	# Espaço (jump sem move_up) pula, inclusive para sair da escada/água.
	if Input.is_action_just_pressed("jump") and not locked:
		var via_up := Input.is_action_pressed("move_up")
		if climbing:
			if not via_up:
				_set_climbing(false)
				velocity.y = -620.0
				velocity.x = direction * 220.0
		elif in_water:
			if not via_up:
				if global_position.y - 42.0 < water_rect.position.y + 70.0:
					in_water = false
					_water_exit_cooldown = 0.35
					velocity.y = -680.0
				else:
					velocity.y = -270.0  # braçada para subir
		elif _near_ladder() and via_up:
			_set_climbing(true)
		else:
			jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		jump_buffer_timer -= get_physics_process_delta_time()
	if not locked and not climbing and not in_water and _near_ladder() \
			and Input.is_action_just_pressed("move_up"):
		jump_buffer_timer = 0.0
		_set_climbing(true)
	# Começar a descer a escada a partir da plataforma.
	if not locked and not climbing and not in_water and _near_ladder() \
			and Input.is_action_just_pressed("move_down") \
			and global_position.y < ladder_rect.position.y + ladder_rect.size.y - 4.0:
		_set_climbing(true)

	# Dash (Shift) com animação e rastro.
	if not locked and Input.is_action_just_pressed("dash") \
			and dash_cooldown_timer <= 0.0 and not climbing and not in_water \
			and not blocking:
		_cancel_attack()
		_cancel_reload()
		if direction != 0.0:
			facing = 1 if direction > 0.0 else -1
			sprite.flip_h = facing < 0
		dash_timer = DASH_TIME
		dash_cooldown_timer = DASH_COOLDOWN
		_ghost_timer = 0.0
		_squash = -0.22
		sprite.play("dash")

	# Trocar de arma: 1 = desarmada, 2 = pistola (se desbloqueada).
	if not locked and Input.is_action_just_pressed("weapon_1"):
		equip_weapon(0)
	if not locked and Input.is_action_just_pressed("weapon_2"):
		if has_pistol:
			equip_weapon(1)
		else:
			notify.emit("Sem arma ainda — procure um baú de arma")
	# Clique esquerdo: desarmada = combo; com pistola = atirar no mouse.
	if not locked and Input.is_action_just_pressed("attack") \
			and not blocking and not climbing and not in_water:
		if current_weapon == 1:
			try_fire()
		elif attack_timer > 0.0:
			attack_buffered = true
		else:
			_start_attack()
	# F = soco/chute mesmo armada (magia removida).
	if not locked and Input.is_action_just_pressed("melee_f") \
			and not blocking and not climbing and not in_water \
			and reload_timer <= 0.0:
		if attack_timer > 0.0:
			attack_buffered = true
		else:
			_start_attack()
	# Recarregar a pistola (R).
	if not locked and Input.is_action_just_pressed("reload") \
			and not climbing and not in_water and not blocking:
		start_reload()
	# Interagir (E) com baú próximo.
	if not locked and Input.is_action_just_pressed("interact") \
			and is_on_floor() and not climbing and not in_water:
		var chest := _nearest_chest()
		if chest != null:
			interact_timer = INTERACT_TIME
			_interact_pending = true
			_pending_chest = chest
			velocity.x = 0.0
			sprite.play("interact")

	# Vitória (debug, tecla V).
	if not locked and Input.is_action_just_pressed("victory_debug") \
			and is_on_floor() and not climbing and not in_water:
		play_victory()


func _update_blocking(locked: bool) -> void:
	blocking = not locked and Input.is_action_pressed("block") \
		and is_on_floor() and not climbing and not in_water \
		and reload_timer <= 0.0
	if blocking and not _was_blocking:
		# Janela de parry começa ao apertar o botão direito.
		parry_window_timer = PARRY_WINDOW
		_cancel_attack()
	_was_blocking = blocking


func _update_crouch(locked: bool) -> void:
	crouching = not locked and is_on_floor() and not climbing and not in_water \
		and not blocking and attack_timer <= 0.0 \
		and Input.is_action_pressed("crouch")
	# Hitbox/colisão menor agachada.
	var target_height := 48.0 if crouching else 84.0
	if absf(_capsule.height - target_height) > 0.1:
		_capsule.height = target_height
		collision_shape.position.y = -target_height / 2.0


func _nearest_chest() -> Node:
	var best: Node = null
	var best_dist := 95.0
	for chest in get_tree().get_nodes_in_group("chest"):
		if chest.has_meta("opened") and chest.get_meta("opened"):
			continue
		var dist: float = global_position.distance_to(chest.global_position)
		if dist < best_dist:
			best_dist = dist
			best = chest
	return best


# ---------------- timers ----------------

func _update_timers(delta: float) -> void:
	dash_cooldown_timer -= delta
	fire_timer -= delta
	_dry_msg_timer -= delta
	parry_window_timer -= delta
	hurt_timer -= delta
	stun_timer -= delta
	revive_timer -= delta
	land_timer -= delta
	victory_timer -= delta
	_parry_timer -= delta
	_shoot_anim_timer -= delta
	_aim_hold_timer -= delta
	if invincible_timer > 0.0:
		invincible_timer -= delta
	combo_window_timer -= delta
	if combo_window_timer <= 0.0 and attack_timer <= 0.0:
		combo_index = 0
	if attack_timer > 0.0:
		attack_timer -= delta
		attack_elapsed += delta
		if not attack_hit_done and attack_elapsed >= ATTACK_IMPACT_TIME:
			attack_hit_done = true
			_apply_melee_hit()
		if attack_timer <= 0.0 and attack_buffered:
			attack_buffered = false
			_start_attack()

	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0 and _reload_pending:
			_reload_pending = false
			var need := MAG_SIZE - ammo_mag
			var moved := mini(need, ammo_reserve)
			ammo_mag += moved
			ammo_reserve -= moved
			_spawn_impact(global_position + Vector2(float(facing) * 30.0, -104),
				Color(1.0, 0.85, 0.45))

	if interact_timer > 0.0:
		interact_timer -= delta
		if interact_timer <= 0.0 and _interact_pending:
			_interact_pending = false
			if is_instance_valid(_pending_chest):
				_apply_chest(_pending_chest)
				_pending_chest.set_meta("opened", true)
				interacted.emit(_pending_chest)
			_pending_chest = null


# ---------------- armas e combate ----------------

func _aim_direction() -> Vector2:
	# Mira a partir da mão estendida, limitada a ±55° da horizontal:
	# é o que o braço da pose shoot acompanha sem quebrar. A bala sai
	# nessa mesma direção (cano, tracer e projétil sempre alinhados).
	var raw: Vector2
	if aim_override.length() > 0.01:
		raw = aim_override.normalized()
	else:
		var origin := global_position + Vector2(float(facing) * 35.0, -122)
		var to_mouse := get_global_mouse_position() - origin
		if to_mouse.length() < 10.0:
			return Vector2(float(facing), 0)
		raw = to_mouse.normalized()
	var side := 1.0 if raw.x >= 0.0 else -1.0
	var ang := clampf(atan2(raw.y, absf(raw.x)),
		-AIM_LIMIT_RAD, AIM_LIMIT_RAD)
	return Vector2(side * cos(ang), sin(ang))


func _sprite_point(src: Vector2) -> Vector2:
	# Ponto da arte 512x448 -> espaço local do jogador, seguindo
	# posição/escala/rotação/espelho atuais do sprite.
	var rel := Vector2((src.x - 256.0) * sprite.scale.x,
		(src.y - 224.0) * sprite.scale.y)
	if sprite.flip_h:
		rel.x = -rel.x
	return sprite.position + rel.rotated(sprite.rotation)


func _hand_anchor() -> Vector2:
	# Centro da mão da frente no quadro atual da animação.
	var anchors: Array = HAND_ANCHORS.get(sprite.animation,
		HAND_ANCHORS["idle"])
	var idx := clampi(sprite.frame, 0, anchors.size() - 1)
	return _sprite_point(anchors[idx])


func equip_weapon(which: int) -> void:
	if which == 1 and not has_pistol:
		return
	if current_weapon == which:
		return
	current_weapon = which
	_aim_hold_timer = 0.0
	_cancel_reload()
	if which == 1:
		var aim_x := _aim_direction().x
		if absf(aim_x) > 0.2:
			facing = 1 if aim_x > 0.0 else -1
			sprite.flip_h = facing < 0
		notify.emit("Pistola equipada — clique atira, R recarrega")
	else:
		notify.emit("Desarmada — clique: soco/soco/chute")


func unlock_pistol() -> void:
	if has_pistol:
		add_ammo(UNLOCK_RESERVE, true)
		return
	has_pistol = true
	ammo_mag = MAG_SIZE
	ammo_reserve += UNLOCK_RESERVE
	current_weapon = 1
	notify.emit("Pistola desbloqueada!")


func add_ammo(amount: int, announce: bool = false) -> void:
	ammo_reserve += amount
	if announce:
		notify.emit("+%d munição" % amount)


func _apply_chest(chest: Node) -> void:
	var kind := str(chest.get_meta("kind")) if chest.has_meta("kind") else "essence"
	match kind:
		"pistol":
			unlock_pistol()
		"ammo":
			add_ammo(AMMO_CHEST_AMOUNT, true)
		_:
			add_essence(INTERACT_ESSENCE)
			notify.emit("+%d essência" % INTERACT_ESSENCE)
	_spawn_impact(chest.global_position + Vector2(0, -46),
		Color(1.0, 0.85, 0.45))


func try_fire() -> bool:
	if current_weapon != 1 or not has_pistol or dead \
			or reload_timer > 0.0 or attack_timer > 0.0 \
			or blocking or climbing or in_water or stun_timer > 0.0 \
			or revive_timer > 0.0 or victory_timer > 0.0:
		return false
	if fire_timer > 0.0:
		return false
	if ammo_mag <= 0:
		# Clique seco + prompt (sem metralhar a mensagem).
		fire_timer = 0.3
		dry_fires += 1
		if _dry_msg_timer <= 0.0:
			_dry_msg_timer = 1.2
			if ammo_reserve > 0:
				notify.emit("Pente vazio — aperte R para recarregar")
			else:
				notify.emit("Sem munição! Procure baús e zumbis")
		return false
	fire_timer = FIRE_COOLDOWN
	ammo_mag -= 1
	shots_fired += 1
	last_shot_damage = PISTOL_DAMAGE
	_shoot_anim_timer = 0.22
	_aim_hold_timer = AIM_HOLD_TIME
	land_timer = 0.0
	var dir := _aim_direction()
	facing = 1 if dir.x >= 0.0 else -1
	sprite.flip_h = facing < 0
	sprite.play("shoot")  # gesto de tiro do pacote
	sprite.frame = 1  # braço já estendido no instante do tiro
	_update_pistol_visual()
	var muzzle := pistol.to_global(pistol.muzzle_local())
	var bullet := Node2D.new()
	bullet.set_script(BulletScript)
	bullet.global_position = muzzle
	get_parent().add_child(bullet)
	bullet.launch(dir, PISTOL_DAMAGE, BULLET_SPEED)
	last_bullet = bullet
	if pistol:
		pistol.fire_flash()
	_spawn_smoke(muzzle, dir)
	var casing := Node2D.new()
	casing.set_script(CasingScript)
	get_parent().add_child(casing)
	casing.eject(pistol.to_global(pistol.ejection_local()), facing)
	# Recuo leve no corpo + tremida curta de câmera.
	if is_on_floor():
		velocity.x -= dir.x * 55.0
	_screen_shake_small()
	return true


func start_reload() -> bool:
	if current_weapon != 1 or not has_pistol or reload_timer > 0.0 \
			or attack_timer > 0.0 or dead or stun_timer > 0.0:
		return false
	if ammo_mag >= MAG_SIZE:
		return false
	if ammo_reserve <= 0:
		if _dry_msg_timer <= 0.0:
			_dry_msg_timer = 1.2
			notify.emit("Sem munição de reserva!")
		return false
	reload_timer = RELOAD_TIME
	_aim_hold_timer = 0.0
	_reload_pending = true
	sprite.play("reload")
	return true


func _spawn_smoke(at: Vector2, dir: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.global_position = at
	p.z_index = 6
	p.amount = 7
	p.lifetime = 0.55
	p.one_shot = true
	p.explosiveness = 0.85
	p.direction = dir
	p.spread = 26.0
	p.initial_velocity_min = 35.0
	p.initial_velocity_max = 85.0
	p.gravity = Vector2(0, -95)  # fumaça leve sobe e dissipa
	p.damping_min = 60.0
	p.damping_max = 110.0
	p.scale_amount_min = 2.5
	p.scale_amount_max = 5.5
	p.color = Color(0.82, 0.8, 0.78, 0.4)
	get_parent().add_child(p)
	p.emitting = true
	get_tree().create_timer(0.9).timeout.connect(p.queue_free)


func _screen_shake_small() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var tween := create_tween()
	tween.tween_property(cam, "offset",
		Vector2(randf_range(-2.5, 2.5), randf_range(-2, 2)), 0.03)
	tween.tween_property(cam, "offset", Vector2.ZERO, 0.06)


func _update_pistol_visual() -> void:
	if pistol == null:
		return
	var show := current_weapon == 1 and has_pistol and not dead \
		and attack_timer <= 0.0 and not blocking and not climbing \
		and not in_water and interact_timer <= 0.0 \
		and victory_timer <= 0.0 and stun_timer <= 0.0 \
		and revive_timer <= 0.0 and hurt_timer <= 0.0 \
		and _parry_timer <= 0.0
	pistol.visible = show
	if not show:
		return
	# Empunhadura exatamente na mão do quadro atual (escala 1: a arma
	# já é desenhada com ~27px, proporção de pistola de mão).
	pistol.position = _hand_anchor()
	pistol.scale = Vector2.ONE
	var dir: Vector2
	if sprite.animation == "shoot":
		# Mirando/atirando: braço estendido da pose shoot e cano na
		# direção da mira (limitada a ±55°, ver _aim_direction).
		dir = _aim_direction()
	else:
		# Porte natural: cano abaixado na mão, acompanhando o balanço
		# do braço no walk/run e a guarda no idle; recarga abaixada
		# junto ao peito, nas duas mãos da pose reload.
		var carry := deg_to_rad(float(CARRY_ANGLE.get(
			sprite.animation, 40.0)))
		dir = Vector2(float(facing) * cos(carry), sin(carry))
	pistol.rotation = dir.angle()
	if dir.x < 0.0:
		pistol.scale.y = -1.0  # espelho: empunhadura continua para baixo

func _cancel_reload() -> void:
	if reload_timer > 0.0:
		reload_timer = 0.0
		_reload_pending = false


func _start_attack() -> void:
	if combo_window_timer <= 0.0:
		combo_index = 0
	var aim_x := get_global_mouse_position().x - global_position.x
	if absf(aim_x) > 12.0:
		facing = 1 if aim_x > 0.0 else -1
		sprite.flip_h = facing < 0
	attack_timer = ATTACK_DURATION
	attack_elapsed = 0.0
	attack_hit_done = false
	combo_window_timer = ATTACK_DURATION + COMBO_WINDOW
	land_timer = 0.0
	_squash = -0.08
	if is_on_floor():
		velocity.x += float(facing) * (150.0 if combo_index < 2 else 190.0)
	sprite.play("kick" if combo_index == 2 else "punch")
	combo_index = (combo_index + 1) % 3


func _cancel_attack() -> void:
	attack_timer = 0.0
	attack_buffered = false
	combo_index = 0
	combo_window_timer = 0.0


func _apply_melee_hit() -> void:
	var idx := (combo_index + 2) % 3
	var reach: float = COMBO_RANGE[idx]
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(enemy) or enemy.get("dead"):
			continue
		var rel: Vector2 = enemy.global_position - global_position
		if rel.x * float(facing) >= -14.0 and rel.x * float(facing) <= reach \
				and absf(rel.y) <= MELEE_HEIGHT:
			enemy.take_damage(COMBO_DAMAGE[idx],
				Vector2(float(facing) * COMBO_KNOCKBACK[idx], -0.25 if idx < 2 else -0.55))
			_spawn_impact(enemy.global_position + Vector2(0, -92), Color(1.0, 0.92, 0.65))
			if idx == 2:
				_screen_shake()


func take_damage(amount: int, from_position: Vector2, source: Node = null) -> void:
	if dead or invincible_timer > 0.0 or revive_timer > 0.0:
		return
	# Parry: apertou o botão direito dentro da janela antes do impacto.
	if blocking and parry_window_timer > 0.0:
		parry_window_timer = 0.0
		_parry_timer = 0.30
		invincible_timer = 0.5
		sprite.play("parry")
		var attacker := source
		if attacker == null:
			attacker = _nearest_enemy(150.0)
		if attacker != null and attacker.has_method("apply_stun"):
			attacker.apply_stun(1.5)
		_spawn_impact(global_position + Vector2(float(facing) * 40.0, -90),
			Color(0.6, 0.95, 1.0))
		return
	var knock := signf(global_position.x - from_position.x)
	if knock == 0.0:
		knock = -float(facing)
	if blocking:
		# Defendido: -70% de dano, empurrão fraco, sem hurt/stun.
		health -= maxi(1, int(round(float(amount) * BLOCK_DAMAGE_FACTOR)))
		invincible_timer = 0.6
		velocity.x = knock * 140.0
		if health <= 0:
			_die()
		return
	health -= amount
	invincible_timer = INVINCIBLE_TIME
	hurt_timer = 0.40
	_cancel_reload()
	_interact_pending = false
	interact_timer = 0.0
	if climbing:
		_set_climbing(false)
	velocity.x = knock * (180.0 if in_water else 380.0)
	if not in_water:
		velocity.y = -260.0
	if health <= 0:
		_die()
		return
	if amount >= STUN_DAMAGE:
		_apply_stun()
	else:
		sprite.play("hurt")


func _nearest_enemy(max_dist: float) -> Node:
	var best: Node = null
	var best_dist := max_dist
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(enemy) or enemy.get("dead"):
			continue
		var dist: float = global_position.distance_to(enemy.global_position)
		if dist < best_dist:
			best_dist = dist
			best = enemy
	return best


func _apply_stun() -> void:
	if dead:
		return
	stun_timer = STUN_TIME
	_cancel_attack()
	sprite.play("stun")


func _die() -> void:
	dead = true
	health = maxi(health, 0)
	_cancel_attack()
	_cancel_reload()
	if climbing:
		_set_climbing(false)
	blocking = false
	crouching = false
	victory_timer = 0.0
	interact_timer = 0.0
	_interact_pending = false
	sprite.play("death")
	died.emit()


func play_victory() -> void:
	if dead or victory_timer > 0.0:
		return
	victory_timer = VICTORY_TIME
	velocity.x = 0.0
	sprite.play("victory")
	victory_started.emit()


func add_essence(amount: int) -> void:
	essence += amount


func respawn(at_position: Vector2) -> void:
	global_position = at_position
	velocity = Vector2.ZERO
	health = MAX_HEALTH
	dead = false
	in_water = false
	submerged = false
	if climbing:
		_set_climbing(false)
	_cancel_attack()
	_cancel_reload()
	stun_timer = 0.0
	hurt_timer = 0.0
	land_timer = 0.0
	revive_timer = 1.0  # revive do pacote dura 1,0s
	invincible_timer = 1.3
	sprite.modulate = Color.WHITE
	sprite.play("revive")


# ---------------- animação e visual ----------------

func _set_anim(anim_name: String) -> void:
	if sprite.animation != anim_name:
		sprite.play(anim_name)


func _update_animation(direction: float) -> void:
	sprite.speed_scale = 1.0
	if dead:
		_set_anim("death")
		return
	if revive_timer > 0.0:
		_set_anim("revive")
		return
	if stun_timer > 0.0:
		_set_anim("stun")
		return
	if _parry_timer > 0.0:
		_set_anim("parry")
		return
	if hurt_timer > 0.0:
		_set_anim("hurt")
		return
	if _shoot_anim_timer > 0.0:
		sprite.speed_scale = 1.0  # shoot do pacote já dura 0,20s
		_set_anim("shoot")
		return
	if current_weapon == 1 and is_on_floor() and absf(direction) <= 0.01 \
			and absf(velocity.x) <= 60.0 and reload_timer <= 0.0 \
			and (_aim_hold_timer > 0.0 or Input.is_action_pressed("attack")):
		# Segura a pose de mira (braço estendido) um instante após
		# atirar / com o clique segurado, cano seguindo o mouse.
		_set_anim("shoot")
		sprite.frame = 1
		sprite.speed_scale = 0.0
		return
	if reload_timer > 0.0:
		sprite.speed_scale = 0.42  # anim de 0,5s esticada p/ 1,2s
		_set_anim("reload")
		return
	if interact_timer > 0.0:
		_set_anim("interact")
		return
	if victory_timer > 0.0:
		_set_anim("victory")
		return
	if attack_timer > 0.0:
		return  # punch/kick mandam até terminar
	if blocking:
		_set_anim("block")
		return
	if dash_timer > 0.0:
		_set_anim("dash")
		return
	if climbing:
		_set_anim("climb")
		if absf(Input.get_axis("move_up", "move_down")) < 0.01:
			sprite.speed_scale = 0.0  # parada na escada congela o ciclo
		return
	if in_water:
		_set_anim("swim")
		return
	if not is_on_floor():
		if velocity.y < -40.0:
			_set_anim("jump")
		elif velocity.y > 60.0:
			_set_anim("fall")
		return
	if crouching:
		_set_anim("crouch_walk" if absf(direction) > 0.01 else "crouch")
		return
	if land_timer > 0.0 and absf(velocity.x) < 180.0:
		_set_anim("land")
		return
	if absf(direction) > 0.01 or absf(velocity.x) > 40.0:
		if Input.is_action_pressed("walk") and absf(velocity.x) <= WALK_SPEED + 30.0:
			_set_anim("walk")
		else:
			_set_anim("run")
	else:
		_set_anim("idle")


func _update_modulate() -> void:
	var color := Color.WHITE
	if submerged:
		color = Color(0.62, 0.85, 1.15)  # tint azulado submersa
	if hurt_timer > 0.22:
		color = Color(2.5, 0.5, 0.5)
	if invincible_timer > 0.0 and not dead and revive_timer <= 0.0 \
			and hurt_timer <= 0.0:
		color.a = 0.45 if int(invincible_timer * 14.0) % 2 == 0 else 1.0
	sprite.modulate = color


func _update_sprite_motion(delta: float) -> void:
	_squash = move_toward(_squash, 0.0, delta * 1.6)
	var base := 0.47  # célula 512x448 do pacote; figura ~167px
	var stretch_x := 1.0 + _squash * 0.9
	var stretch_y := 1.0 - _squash
	if dash_timer > 0.0:
		stretch_x = 1.18
		stretch_y = 0.88
	var tilt := 0.0
	var target_y := -84.0  # pivô (256,400): pés na origem
	var idle_still := sprite.animation == "idle" and is_on_floor() \
		and absf(velocity.x) <= 40.0
	if idle_still:
		# Idle em guarda: nenhum squash/pulso/micro-movimento por
		# código; bounce de peso está nas poses do pacote.
		_squash = 0.0
		stretch_x = 1.0
		stretch_y = 1.0
	elif sprite.animation == "fall":
		target_y = -84.0
		tilt = clampf(velocity.y / 3200.0, 0.0, 0.18) * float(facing)
	elif in_water:
		target_y = -80.0
		tilt = clampf(velocity.y / 900.0, -0.22, 0.22) * float(facing)
	elif climbing:
		tilt = 0.0
	elif not is_on_floor():
		tilt = clampf(velocity.y / 2600.0, -0.16, 0.22) * float(facing)
	elif absf(velocity.x) > 40.0 and sprite.animation == "run":
		tilt = 0.07 * float(facing) + sin(Time.get_ticks_msec() / 90.0) * 0.015
	elif absf(velocity.x) > 40.0:
		tilt = 0.03 * float(facing)
	var blend := clampf(delta * 18.0, 0.0, 1.0)
	sprite.scale = sprite.scale.lerp(Vector2(base * stretch_x, base * stretch_y), blend)
	sprite.position.y = lerpf(sprite.position.y,
		target_y + (1.0 - stretch_y) * 84.0, blend)
	sprite.rotation = lerpf(sprite.rotation, tilt, clampf(delta * 10.0, 0.0, 1.0))


func _spawn_ghost() -> void:
	# Rastro do dash: cópia translúcida do quadro atual que some.
	if sprite.sprite_frames == null:
		return
	var ghost := Sprite2D.new()
	ghost.add_to_group("dash_ghost")
	ghost.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	ghost.global_position = sprite.global_position
	ghost.scale = sprite.scale
	ghost.rotation = sprite.rotation
	ghost.flip_h = sprite.flip_h
	ghost.modulate = Color(0.55, 0.85, 1.0, 0.45)
	ghost.z_index = 1
	get_parent().add_child(ghost)
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.28)
	tween.tween_callback(ghost.queue_free)


func _spawn_splash() -> void:
	_spawn_impact(Vector2(global_position.x, water_rect.position.y + 6.0),
		Color(0.6, 0.85, 1.0))


func _spawn_impact(at: Vector2, color: Color) -> void:
	var p := CPUParticles2D.new()
	p.global_position = at
	p.z_index = 6
	p.amount = 14
	p.lifetime = 0.32
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector2(float(facing), -0.3)
	p.spread = 55.0
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 240.0
	p.gravity = Vector2(0, 420)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.5
	p.color = color
	get_parent().add_child(p)
	p.emitting = true
	get_tree().create_timer(0.6).timeout.connect(p.queue_free)


func _screen_shake() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var tween := create_tween()
	for i in 4:
		tween.tween_property(cam, "offset",
			Vector2(randf_range(-5, 5), randf_range(-4, 4)), 0.03)
	tween.tween_property(cam, "offset", Vector2.ZERO, 0.05)
