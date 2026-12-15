extends CharacterBody2D
## Zumbi comum — patrulha, persegue a Luna e ataca com as garras.

const SPEED_PATROL := 45.0
const SPEED_CHASE := 95.0
const DETECT_RANGE := 350.0
const ATTACK_RANGE := 78.0
const ATTACK_COOLDOWN := 1.0
const ATTACK_DAMAGE := 10
const GRAVITY := 2000.0

var health := 30
var spawn_x := 0.0
var patrol_dir := 1
var attack_timer := 0.0
var flash_timer := 0.0
var dead := false
var player: Node2D = null

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

const EssenceScript := preload("res://scripts/essence.gd")


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1
	spawn_x = global_position.x
	player = get_tree().get_first_node_in_group("player")
	_build_sprite_frames()
	sprite.play("walk")


func _build_sprite_frames() -> void:
	var frames := SpriteFrames.new()
	frames.add_animation("walk")
	frames.set_animation_speed("walk", 7.0)
	frames.set_animation_loop("walk", true)
	for i in 8:
		frames.add_frame("walk", load("res://assets/sprites/zumbi_walk_%d.png" % i))
	frames.add_animation("attack")
	frames.set_animation_speed("attack", 8.0)
	frames.set_animation_loop("attack", false)
	for i in 4:
		frames.add_frame("attack", load("res://assets/sprites/zumbi_attack_%d.png" % i))
	sprite.sprite_frames = frames


func _physics_process(delta: float) -> void:
	if dead:
		return
	attack_timer -= delta
	if flash_timer > 0.0:
		flash_timer -= delta
		if flash_timer <= 0.0:
			sprite.modulate = Color.WHITE
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 980.0)
	else:
		velocity.y = 0.0

	var move_dir := 0.0
	var speed := SPEED_PATROL
	if is_instance_valid(player):
		var dist := global_position.distance_to(player.global_position)
		var dx: float = player.global_position.x - global_position.x
		if dist <= ATTACK_RANGE and absf(player.global_position.y - global_position.y) < 90.0:
			_face(signf(dx))
			if attack_timer <= 0.0:
				attack_timer = ATTACK_COOLDOWN
				sprite.play("attack")
				if player.has_method("take_damage"):
					player.take_damage(ATTACK_DAMAGE, global_position)
		elif dist <= DETECT_RANGE:
			move_dir = signf(dx)
			speed = SPEED_CHASE
		else:
			move_dir = _patrol()
	else:
		move_dir = _patrol()

	if move_dir != 0.0:
		_face(move_dir)
		velocity.x = move_dir * speed
		if sprite.animation != "walk" or not sprite.is_playing():
			sprite.play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	move_and_slide()


func _patrol() -> float:
	if global_position.x > spawn_x + 90.0:
		patrol_dir = -1
	elif global_position.x < spawn_x - 90.0:
		patrol_dir = 1
	return float(patrol_dir)


func _face(dir: float) -> void:
	if dir != 0.0:
		sprite.flip_h = dir < 0.0


func take_damage(amount: int, direction: Vector2) -> void:
	if dead:
		return
	health -= amount
	flash_timer = 0.12
	sprite.modulate = Color(2.5, 0.6, 0.6)
	velocity.x = direction.x * 220.0
	if health <= 0:
		_die()


func _die() -> void:
	dead = true
	collision_layer = 0
	collision_mask = 0
	sprite.modulate = Color(0.7, 0.7, 0.7, 0.9)
	# Solta a essência que voa até a Luna.
	var essence := Area2D.new()
	essence.set_script(EssenceScript)
	essence.global_position = global_position + Vector2(0, -60)
	get_parent().add_child(essence)
	# Cai de lado e some.
	var tween := create_tween()
	tween.tween_property(sprite, "rotation", -PI / 2.0 * (1.0 if sprite.flip_h else -1.0), 0.45)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.7)
	tween.tween_callback(queue_free)
