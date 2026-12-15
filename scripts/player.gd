extends CharacterBody2D
## Luna — movimentação precisa estilo Celeste.
## Aceleração/desaceleração suaves, pulo de altura variável,
## coyote time, jump buffer e gravidade maior na queda.

const SPEED := 340.0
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

# Etapa 2 — combate e magia.
const MAX_HEALTH := 100
const MAX_MANA := 100.0
const MANA_COST := 10.0
const MANA_REGEN := 14.0
const SHOOT_COOLDOWN := 0.25
const PROJECTILE_SPEED := 920.0
const INVINCIBLE_TIME := 0.8

signal died

var health := MAX_HEALTH
var mana := MAX_MANA
var essence := 0
var shoot_timer := 0.0
var invincible_timer := 0.0
var dead := false

const ProjectileScript := preload("res://scripts/projectile.gd")

var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var dash_timer := 0.0
var dash_cooldown_timer := 0.0
var facing := 1
var _was_on_floor := false
var _squash := 0.0  # >0 achata (pouso), <0 estica (pulo/dash)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	_build_sprite_frames()
	sprite.play("idle")


func _build_sprite_frames() -> void:
	var frames := SpriteFrames.new()
	_add_animation(frames, "idle", "idle", 4, 6.0)
	_add_animation(frames, "run", "run", 8, 14.0)
	# jump usa os quadros de impulso/subida; fall usa o de queda.
	frames.add_animation("jump")
	frames.set_animation_speed("jump", 8.0)
	frames.set_animation_loop("jump", false)
	frames.add_frame("jump", load("res://assets/sprites/luna_jump_1.png"))
	frames.add_frame("jump", load("res://assets/sprites/luna_jump_2.png"))
	frames.add_animation("fall")
	frames.set_animation_speed("fall", 7.0)
	frames.set_animation_loop("fall", true)
	frames.add_frame("fall", load("res://assets/sprites/luna_jump_2.png"))
	frames.add_frame("fall", load("res://assets/sprites/luna_jump_3.png"))
	sprite.sprite_frames = frames


func _add_animation(frames: SpriteFrames, anim: String, prefix: String, count: int, fps: float) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, true)
	for i in count:
		frames.add_frame(anim, load("res://assets/sprites/luna_%s_%d.png" % [prefix, i]))


func _physics_process(delta: float) -> void:
	var direction := 0.0 if dead else Input.get_axis("move_left", "move_right")
	if direction != 0.0:
		facing = 1 if direction > 0.0 else -1
		sprite.flip_h = facing < 0

	# Timers de coyote e buffer.
	if is_on_floor():
		coyote_timer = COYOTE_TIME
	else:
		coyote_timer -= delta
	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		jump_buffer_timer -= delta
	dash_cooldown_timer -= delta

	# Dash básico (Shift): impulso horizontal curto.
	if Input.is_action_just_pressed("dash") and dash_cooldown_timer <= 0.0:
		dash_timer = DASH_TIME
		_squash = -0.22
		dash_cooldown_timer = DASH_COOLDOWN

	if dash_timer > 0.0:
		dash_timer -= delta
		velocity.x = facing * DASH_SPEED
		velocity.y = 0.0
	else:
		# Movimento horizontal suave.
		var accel := ACCELERATION if is_on_floor() else AIR_ACCELERATION
		if direction != 0.0:
			velocity.x = move_toward(velocity.x, direction * SPEED, accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, DECELERATION * delta)

		# Gravidade: sobe mais leve, cai mais rápido (sensação Celeste).
		if not is_on_floor():
			var gravity := GRAVITY_RISE if velocity.y < 0.0 else GRAVITY_FALL
			velocity.y = minf(velocity.y + gravity * delta, MAX_FALL_SPEED)

		# Pulo com coyote + buffer.
		if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
			velocity.y = JUMP_VELOCITY
			_squash = -0.18
			jump_buffer_timer = 0.0
			coyote_timer = 0.0

		# Altura variável: soltar o botão corta o pulo.
		if Input.is_action_just_released("jump") and velocity.y < 0.0:
			velocity.y *= JUMP_CUT_MULTIPLIER

	# Etapa 2: mana regenera, timers de tiro/invencibilidade.
	mana = minf(mana + MANA_REGEN * delta, MAX_MANA)
	shoot_timer -= delta
	if invincible_timer > 0.0:
		invincible_timer -= delta
		sprite.modulate.a = 0.45 if int(invincible_timer * 14.0) % 2 == 0 else 1.0
		if invincible_timer <= 0.0:
			sprite.modulate = Color.WHITE
	if not dead and Input.is_action_pressed("shoot") and shoot_timer <= 0.0 and mana >= MANA_COST:
		_shoot()

	var fall_speed := velocity.y
	move_and_slide()
	# Squash & stretch: achata ao pousar, estica ao pular/dash.
	if is_on_floor() and not _was_on_floor and fall_speed > 260.0:
		_squash = clampf(fall_speed / 1400.0, 0.12, 0.3)
	_was_on_floor = is_on_floor()
	_update_animation(direction)
	_update_sprite_motion(delta)


func _update_animation(direction: float) -> void:
	var target := "idle"
	if not is_on_floor():
		target = "jump" if velocity.y < 0.0 else "fall"
	elif absf(direction) > 0.01 or absf(velocity.x) > 40.0:
		target = "run"
	if sprite.animation != target:
		sprite.play(target)


func _shoot() -> void:
	shoot_timer = SHOOT_COOLDOWN
	mana -= MANA_COST
	var origin := global_position + Vector2(0, -62)
	var target := get_global_mouse_position()
	var direction := (target - origin)
	if direction.length() < 8.0:
		direction = Vector2(facing, 0)
	direction = direction.normalized()
	facing = 1 if direction.x >= 0.0 else -1
	sprite.flip_h = facing < 0
	var projectile := Area2D.new()
	projectile.set_script(ProjectileScript)
	projectile.global_position = origin + direction * 26.0
	get_parent().add_child(projectile)
	projectile.launch(direction, PROJECTILE_SPEED)


func take_damage(amount: int, from_position: Vector2) -> void:
	if dead or invincible_timer > 0.0:
		return
	health -= amount
	invincible_timer = INVINCIBLE_TIME
	sprite.modulate = Color(2.5, 0.5, 0.5)
	var knock := signf(global_position.x - from_position.x)
	if knock == 0.0:
		knock = -float(facing)
	velocity.x = knock * 380.0
	velocity.y = -260.0
	if health <= 0:
		dead = true
		died.emit()


func add_essence(amount: int) -> void:
	essence += amount


func respawn(at_position: Vector2) -> void:
	global_position = at_position
	velocity = Vector2.ZERO
	health = MAX_HEALTH
	mana = MAX_MANA
	invincible_timer = 1.0
	dead = false
	sprite.modulate = Color.WHITE


func _update_sprite_motion(delta: float) -> void:
	# Inclinação do corpo conforme o movimento: reforça o balanço do
	# rabo de cavalo desenhado (corrida, subida, queda e dash).
	_squash = move_toward(_squash, 0.0, delta * 1.6)
	var base := 0.55
	var stretch_x := 1.0 + _squash * 0.9
	var stretch_y := 1.0 - _squash
	if dash_timer > 0.0:
		stretch_x = 1.18
		stretch_y = 0.88
	sprite.scale = Vector2(base * stretch_x, base * stretch_y)
	sprite.position.y = -86.0 + (1.0 - stretch_y) * 88.0
	var tilt := 0.0
	if not is_on_floor():
		tilt = clampf(velocity.y / 2600.0, -0.16, 0.22) * float(facing)
	elif absf(velocity.x) > 40.0:
		tilt = 0.07 * float(facing) + sin(Time.get_ticks_msec() / 90.0) * 0.015
	sprite.rotation = lerpf(sprite.rotation, tilt, clampf(delta * 10.0, 0.0, 1.0))
