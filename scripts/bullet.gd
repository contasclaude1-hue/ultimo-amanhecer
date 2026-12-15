extends Node2D
## Bala de verdade da pistola: projétil rápido (1600px/s) com varredura
## por raycast do ponto anterior ao novo (anti-túnel), tracer luminoso,
## impacto com faíscas/poeira em parede/chão e flash/recuo no zumbi
## (via take_damage). Dano padrão 15 (zumbi de 30 HP = 2 tiros).

var velocity := Vector2.ZERO
var damage := 15
var life := 1.1
var age := 0.0
var hit_done := false
var hit_headshot := false
var shooter: Node = null

const SPEED := 1600.0


func _ready() -> void:
	add_to_group("bullet")
	z_index = 7


func launch(direction: Vector2, p_damage: int = 15,
		speed: float = SPEED) -> void:
	damage = p_damage
	velocity = direction.normalized() * speed
	rotation = velocity.angle()


func _physics_process(delta: float) -> void:
	age += delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if hit_done:
		return
	# Varredura: testa o segmento inteiro percorrido neste frame.
	var from := global_position
	var to := from + velocity * delta
	var query := PhysicsRayQueryParameters2D.create(from, to, 1 | 32)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit.position
		_resolve_hit(hit.collider, hit.normal)
		return
	global_position = to
	queue_redraw()


func _resolve_hit(collider: Object, normal: Vector2) -> void:
	if hit_done:
		return
	hit_done = true
	var enemy: Node = null
	if collider is Area2D and collider.is_in_group("enemy_hurtbox"):
		enemy = collider.get_parent()
	elif collider is Node2D and collider.is_in_group("enemy"):
		enemy = collider
	if enemy != null and enemy.has_method("take_damage") \
			and not enemy.get("dead"):
		hit_headshot = global_position.y < enemy.global_position.y - 128.0
		enemy.take_damage(damage, velocity.normalized() * 1.25)
		_spawn_impact(Color(0.75, 0.2, 0.16), Color(0.5, 1.0, 0.75),
			-normal, 16)
	else:
		# Parede/chão: faísca laranja + poeira (mais poeira no chão).
		var floor_hit := normal.y < -0.5
		_spawn_impact(Color(1.0, 0.72, 0.3),
			Color(0.72, 0.62, 0.5) if floor_hit else Color(0.6, 0.55, 0.5),
			normal, 18 if floor_hit else 13)
	queue_free()


func _draw() -> void:
	# Tracer: rastro luminoso atrás da ponta (+x local = direção).
	draw_line(Vector2(-36, 0), Vector2(2, 0), Color(1.0, 0.62, 0.15, 0.28), 4.0)
	draw_line(Vector2(-28, 0), Vector2(3, 0), Color(1.0, 0.8, 0.3, 0.75), 2.2)
	draw_line(Vector2(-17, 0), Vector2(4, 0), Color(1.0, 0.96, 0.8, 1.0), 1.3)
	draw_circle(Vector2(4, 0), 2.6, Color(1, 1, 1))


func _spawn_impact(spark: Color, dust: Color, dir: Vector2,
		amount: int) -> void:
	var parent := get_parent()
	if parent == null:
		return
	for spec in [[spark, 320.0, 0.32, 2.2], [dust, 130.0, 0.55, 4.2]]:
		var p := CPUParticles2D.new()
		p.global_position = global_position
		p.z_index = 7
		p.amount = amount
		p.lifetime = spec[2]
		p.one_shot = true
		p.explosiveness = 0.92
		p.direction = dir if dir.length() > 0.01 else Vector2.UP
		p.spread = 62.0
		p.initial_velocity_min = spec[1] * 0.35
		p.initial_velocity_max = spec[1]
		p.gravity = Vector2(0, 520)
		p.scale_amount_min = spec[3] * 0.6
		p.scale_amount_max = spec[3]
		p.color = spec[0]
		parent.add_child(p)
		p.emitting = true
		get_tree().create_timer(0.9).timeout.connect(p.queue_free)
