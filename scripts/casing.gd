extends Node2D
## Cápsula deflagrada ejetada ao atirar: física simples (gravidade,
## giro, quique no chão via raycast para baixo), some após ~3s.

var velocity := Vector2.ZERO
var spin := 0.0
var age := 0.0
var resting := false


func _ready() -> void:
	add_to_group("casing")
	z_index = 4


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


func _draw() -> void:
	# Latão com base mais escura.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-1.6, -3.2), Vector2(1.6, -3.2), Vector2(1.6, 3.2),
		Vector2(-1.6, 3.2)]), Color(0.88, 0.64, 0.24))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-1.6, 1.8), Vector2(1.6, 1.8), Vector2(1.6, 3.2),
		Vector2(-1.6, 3.2)]), Color(0.62, 0.42, 0.16))
	draw_line(Vector2(-0.6, -3.2), Vector2(-0.6, 3.2), Color(1.0, 0.85, 0.45), 1.2)
