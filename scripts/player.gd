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

var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var dash_timer := 0.0
var dash_cooldown_timer := 0.0
var facing := 1

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	_build_sprite_frames()
	sprite.play("idle")


func _build_sprite_frames() -> void:
	var frames := SpriteFrames.new()
	_add_animation(frames, "idle", "idle", 4, 6.0)
	_add_animation(frames, "run", "run", 8, 12.0)
	# jump usa os quadros de impulso/subida; fall usa o de queda.
	frames.add_animation("jump")
	frames.set_animation_speed("jump", 8.0)
	frames.set_animation_loop("jump", false)
	frames.add_frame("jump", load("res://assets/sprites/luna_jump_1.png"))
	frames.add_frame("jump", load("res://assets/sprites/luna_jump_2.png"))
	frames.add_animation("fall")
	frames.set_animation_speed("fall", 6.0)
	frames.set_animation_loop("fall", true)
	frames.add_frame("fall", load("res://assets/sprites/luna_jump_3.png"))
	sprite.sprite_frames = frames


func _add_animation(frames: SpriteFrames, anim: String, prefix: String, count: int, fps: float) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, true)
	for i in count:
		frames.add_frame(anim, load("res://assets/sprites/luna_%s_%d.png" % [prefix, i]))


func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("move_left", "move_right")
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
			jump_buffer_timer = 0.0
			coyote_timer = 0.0

		# Altura variável: soltar o botão corta o pulo.
		if Input.is_action_just_released("jump") and velocity.y < 0.0:
			velocity.y *= JUMP_CUT_MULTIPLIER

	move_and_slide()
	_update_animation(direction)


func _update_animation(direction: float) -> void:
	var target := "idle"
	if not is_on_floor():
		target = "jump" if velocity.y < 0.0 else "fall"
	elif absf(direction) > 0.01 or absf(velocity.x) > 40.0:
		target = "run"
	if sprite.animation != target:
		sprite.play(target)
