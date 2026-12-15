extends CharacterBody2D
## Luna — movimentação precisa estilo Celeste + rework total de animações.
## 25 animações carregadas por tabela (contagem/FPS/loop), mecânicas:
## andar (Ctrl), correr, pular/cair/pousar, dash com rastro, agachar,
## escalar escada, nadar, combo soco/soco/chute, cast+shoot+charge de
## magia, recanalizar mana (R), defender/parry (botão direito), hurt,
## stun, death/revive, interagir (E) e vitória.

signal died
signal victory_started
signal interacted(node)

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
const MAX_MANA := 100.0
const MANA_COST := 10.0
const MANA_REGEN := 14.0
const SHOOT_COOLDOWN := 0.40  # ciclo cast+shoot de um toque de F
const CAST_TIME := 0.20  # cast curto (anim acelerada), depois shoot
const CHARGE_MAX_TIME := 1.0
const CHARGE_MANA_PER_SECOND := 10.0  # extra além dos 10 base (máx. +10)
const PROJECTILE_SPEED := 920.0
const INVINCIBLE_TIME := 0.8
const RELOAD_TIME := 0.50
const RELOAD_MANA := 50.0
const RELOAD_COOLDOWN := 4.0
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
# charge/block/crouch são one-shot e o código repete o trecho de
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

const ProjectileScript := preload("res://scripts/projectile.gd")

var health := MAX_HEALTH
var mana := MAX_MANA
var essence := 0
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
var casting := false
var charging := false
var charge_time := 0.0
var parry_window_timer := 0.0
var stun_timer := 0.0
var revive_timer := 0.0
var hurt_timer := 0.0
var land_timer := 0.0
var reload_timer := 0.0
var reload_cooldown_timer := 0.0
var interact_timer := 0.0
var victory_timer := 0.0
var last_projectile: Node2D = null
var last_shot_damage := 0
var last_shot_scale := 1.0

var shoot_timer := 0.0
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
var _cast_timer := 0.0
var _pending_shoot := false
var _shoot_anim_timer := 0.0
var _parry_timer := 0.0
var _reload_pending := false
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
var _charge_particles: CPUParticles2D


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	# Duplica a cápsula para agachar sem mexer no recurso da cena.
	_capsule = (collision_shape.shape as CapsuleShape2D).duplicate()
	collision_shape.shape = _capsule
	_build_sprite_frames()
	_build_particles()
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
	_charge_particles = CPUParticles2D.new()
	_charge_particles.name = "ChargeParticles"
	_charge_particles.position = Vector2(34, -72)
	_charge_particles.z_index = 6
	_charge_particles.amount = 36
	_charge_particles.lifetime = 0.4
	_charge_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_charge_particles.emission_sphere_radius = 26.0
	_charge_particles.direction = Vector2(0, -1)
	_charge_particles.spread = 70.0
	_charge_particles.initial_velocity_min = 30.0
	_charge_particles.initial_velocity_max = 110.0
	_charge_particles.gravity = Vector2(0, -160)
	_charge_particles.scale_amount_min = 2.0
	_charge_particles.scale_amount_max = 5.0
	_charge_particles.color = Color(0.45, 0.8, 1.0, 0.9)
	_charge_particles.emitting = false
	add_child(_charge_particles)


func _on_animation_finished() -> void:
	# Sustentação: repete só o trecho final enquanto segura a tecla.
	if sprite.animation == "charge" and charging:
		sprite.play("charge")
		sprite.frame = 2
	elif sprite.animation == "block" and blocking:
		sprite.play("block")
		sprite.frame = 2
	elif sprite.animation == "crouch" and crouching:
		sprite.play("crouch")
		sprite.frame = 2


func _control_locked() -> bool:
	return dead or revive_timer > 0.0 or stun_timer > 0.0 \
		or victory_timer > 0.0 or interact_timer > 0.0 or reload_timer > 0.0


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
	if casting or charging:
		var aim_x := get_global_mouse_position().x - global_position.x
		if absf(aim_x) > 12.0:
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
	_charge_particles.emitting = casting or charging
	_charge_particles.position.x = float(facing) * 34.0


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
			_cancel_cast()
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
		_cancel_cast()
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
	elif casting or charging:
		speed_cap = 60.0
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
			and not blocking and not casting and not charging:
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

	# Combo corpo a corpo.
	if not locked and Input.is_action_just_pressed("attack") \
			and not blocking and not casting and not charging \
			and not climbing and not in_water:
		if attack_timer > 0.0:
			attack_buffered = true
		else:
			_start_attack()

	# Magia: toque de F = cast curto + shoot; segurar = charge.
	if not locked and Input.is_action_just_pressed("shoot") \
			and not blocking and not climbing and not in_water \
			and shoot_timer <= 0.0 and mana >= MANA_COST:
		_start_cast()
	if Input.is_action_just_released("shoot"):
		if casting:
			_pending_shoot = true
		elif charging:
			_fire_charged()

	# Recanalizar mana (R): parada no chão, sem atacar/defender.
	if not locked and Input.is_action_just_pressed("reload") \
			and is_on_floor() and not climbing and not in_water \
			and not blocking and not casting and not charging \
			and attack_timer <= 0.0 and reload_cooldown_timer <= 0.0 \
			and absf(velocity.x) < 60.0 and mana < MAX_MANA:
		reload_timer = RELOAD_TIME
		_reload_pending = true
		sprite.play("reload")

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
		and not casting and not charging
	if blocking and not _was_blocking:
		# Janela de parry começa ao apertar o botão direito.
		parry_window_timer = PARRY_WINDOW
		_cancel_attack()
	_was_blocking = blocking


func _update_crouch(locked: bool) -> void:
	crouching = not locked and is_on_floor() and not climbing and not in_water \
		and not blocking and not casting and not charging and attack_timer <= 0.0 \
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
	shoot_timer -= delta
	reload_cooldown_timer -= delta
	parry_window_timer -= delta
	hurt_timer -= delta
	stun_timer -= delta
	revive_timer -= delta
	land_timer -= delta
	victory_timer -= delta
	_parry_timer -= delta
	_shoot_anim_timer -= delta
	if invincible_timer > 0.0:
		invincible_timer -= delta
	# Mana regenera (pausa enquanto canaliza/carrega/recanaliza).
	if not casting and not charging and reload_timer <= 0.0:
		mana = minf(mana + MANA_REGEN * delta, MAX_MANA)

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

	if casting:
		_cast_timer -= delta
		if _cast_timer <= 0.0:
			if _pending_shoot or not Input.is_action_pressed("shoot"):
				_fire(0.0)
			else:
				casting = false
				charging = true
				charge_time = 0.0
				sprite.play("charge")
	elif charging:
		charge_time += delta
		mana = maxf(mana - CHARGE_MANA_PER_SECOND * delta, 0.0)
		if charge_time >= CHARGE_MAX_TIME or mana <= 0.0:
			_fire_charged()

	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0 and _reload_pending:
			_reload_pending = false
			mana = minf(mana + RELOAD_MANA, MAX_MANA)
			reload_cooldown_timer = RELOAD_COOLDOWN
			_spawn_impact(global_position + Vector2(0, -80), Color(0.45, 0.85, 1.0))

	if interact_timer > 0.0:
		interact_timer -= delta
		if interact_timer <= 0.0 and _interact_pending:
			_interact_pending = false
			add_essence(INTERACT_ESSENCE)
			if is_instance_valid(_pending_chest):
				_pending_chest.set_meta("opened", true)
				interacted.emit(_pending_chest)
			_pending_chest = null


# ---------------- combate e magia ----------------

func _start_cast() -> void:
	shoot_timer = SHOOT_COOLDOWN
	mana -= MANA_COST
	casting = true
	charging = false
	_pending_shoot = false
	_cast_timer = CAST_TIME
	land_timer = 0.0
	sprite.play("cast")


func _fire_charged() -> void:
	_fire(clampf(charge_time / CHARGE_MAX_TIME, 0.0, 1.0))


func _fire(charge_fraction: float) -> void:
	casting = false
	charging = false
	_pending_shoot = false
	_shoot_anim_timer = 0.28
	sprite.play("shoot")
	var damage := int(round(10.0 + 20.0 * charge_fraction))
	var power_scale := 1.0 + charge_fraction
	last_shot_damage = damage
	last_shot_scale = power_scale
	var origin := global_position + Vector2(0, -62)
	var target := get_global_mouse_position()
	var direction := target - origin
	if direction.length() < 8.0:
		direction = Vector2(float(facing), 0)
	direction = direction.normalized()
	facing = 1 if direction.x >= 0.0 else -1
	sprite.flip_h = facing < 0
	var projectile := Area2D.new()
	projectile.set_script(ProjectileScript)
	projectile.global_position = origin + direction * 26.0
	get_parent().add_child(projectile)
	projectile.launch(direction, PROJECTILE_SPEED + 180.0 * charge_fraction,
		damage, power_scale)
	last_projectile = projectile


func _cancel_cast() -> void:
	casting = false
	charging = false
	_pending_shoot = false
	charge_time = 0.0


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
	_cancel_cast()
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
	_cancel_cast()
	sprite.play("stun")


func _die() -> void:
	dead = true
	health = maxi(health, 0)
	_cancel_attack()
	_cancel_cast()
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
	mana = MAX_MANA
	dead = false
	in_water = false
	submerged = false
	if climbing:
		_set_climbing(false)
	_cancel_attack()
	_cancel_cast()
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
	if casting:
		sprite.speed_scale = 1.0  # cast do pacote já dura 0,20s
		_set_anim("cast")
		return
	if charging:
		_set_anim("charge")
		return
	if _shoot_anim_timer > 0.0:
		sprite.speed_scale = 1.0  # shoot do pacote já dura 0,20s
		_set_anim("shoot")
		return
	if reload_timer > 0.0:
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
	if charging:
		var frac := clampf(charge_time / CHARGE_MAX_TIME, 0.0, 1.0)
		color = color.lerp(Color(0.75, 0.95, 1.6), frac * 0.8)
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
