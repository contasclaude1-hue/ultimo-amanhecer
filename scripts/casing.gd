extends Node2D
## Cápsula deflagrada ejetada ao atirar: física simples (gravidade,
## giro, quique no chão via raycast para baixo), some após ~3s.

var velocity := Vector2.ZERO
var spin := 0.0
var age := 0.0
var resting := false
var kind := "capsula"  # "capsula" ou "cartucho" (espingarda)
var _sprite: AnimatedSprite2D


func _ready() -> void:
	add_to_group("casing")
	z_index = 4
	_sprite = AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("fx")
	frames.set_animation_speed("fx", 14.0)
	frames.set_animation_loop("fx", true)
	if kind == "cartucho":
		frames.add_frame("fx", load(
			"res://assets/efeitos/arsenal/efeito_cartucho_espingarda_00.png"))
	else:
		for i in 4:
			frames.add_frame("fx", load(
				"res://assets/efeitos/arsenal/efeito_capsula_%02d.png" % i))
	_sprite.sprite_frames = frames
	_sprite.scale = Vector2.ONE * 0.32
	add_child(_sprite)
	_sprite.play("fx")


func eject(from: Vector2, side: int) -> void:
	global_position = from
	velocity = Vector2(-float(side) * randf_range(55.0, 110.0),
		randf_range(-230.0, -170.0))
	spin = randf_range(-14.0, 14.0)


func _physics_process(delta: float) -> void:
	age += delta
	if age > 3.0:
		modulate.a = maxf(1.0 - (age - 3.0) * 2.5, 0.0)
		if age > 3.45:
			queue_free()
			return
	if resting:
		return
	velocity.y += 950.0 * delta
	var next := global_position + velocity * delta
	if velocity.y > 0.0:
		var query := PhysicsRayQueryParameters2D.create(
			global_position, next + Vector2(0, 3), 1)
		query.collide_with_areas = false
		query.collide_with_bodies = true
		var hit := get_world_2d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			next.y = hit.position.y - 2.0
			if velocity.y > 130.0:
				velocity.y = -velocity.y * 0.36
				velocity.x *= 0.55
				spin *= 0.5
			else:
				velocity = Vector2.ZERO
				resting = true
				rotation = roundf(rotation / (PI / 2.0)) * (PI / 2.0)
	global_position = next
	rotation += spin * delta
