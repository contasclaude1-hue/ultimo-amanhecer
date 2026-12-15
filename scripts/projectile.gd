extends Area2D
## Bola de fogo azul — magia principal da Luna.
## Núcleo brilhante, chamas tremulantes desenhadas, rastro de partículas,
## luz pulsante e explosão de impacto. Colisão com varredura (raycast do
## ponto anterior ao novo) para não atravessar o inimigo a 920px/s.

var velocity := Vector2.ZERO
var damage := 10
var power_scale := 1.0
var life := 1.2
var age := 0.0
var _hit_done := false

var _light: PointLight2D
var _trail: GPUParticles2D


func _ready() -> void:
	add_to_group("projectile")
	collision_layer = 8
	collision_mask = 1 | 32  # mundo + hurtbox dos inimigos
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 16.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	_build_trail()
	_build_light()


func _build_trail() -> void:
	_trail = GPUParticles2D.new()
	_trail.amount = 48
	_trail.lifetime = 0.45
	_trail.local_coords = false
	_trail.z_index = -1
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(-1, 0, 0)
	mat.spread = 28.0
	mat.initial_velocity_min = 40.0
	mat.initial_velocity_max = 130.0
	mat.gravity = Vector3(0, -60, 0)  # chama sobe
	mat.scale_min = 3.0
	mat.scale_max = 7.0
	mat.damping_min = 60.0
	mat.damping_max = 120.0
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.75, 0.95, 1.0, 0.95))
	gradient.set_color(1, Color(0.05, 0.25, 1.0, 0.0))
	gradient.add_point(0.45, Color(0.15, 0.55, 1.0, 0.8))
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	mat.color_ramp = ramp
	_trail.process_material = mat
	_trail.texture = _soft_dot()
	add_child(_trail)


func _build_light() -> void:
	_light = PointLight2D.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.45, 0.75, 1.0, 0.85))
	gradient.set_color(1, Color(0.1, 0.3, 1.0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_light.texture = tex
	_light.energy = 1.1
	_light.texture_scale = 1.6
	add_child(_light)


func launch(direction: Vector2, speed: float, p_damage: int = 10,
		p_power_scale: float = 1.0) -> void:
	damage = p_damage
	power_scale = p_power_scale
	scale = Vector2.ONE * power_scale
	velocity = direction.normalized() * speed
	rotation = velocity.angle()
	if _trail:
		var mat := _trail.process_material as ParticleProcessMaterial
		var back := -velocity.normalized()
		mat.direction = Vector3(back.x, back.y, 0)


func _physics_process(delta: float) -> void:
	age += delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	# Varredura: testa o segmento inteiro percorrido neste frame,
	# assim o projétil rápido não "pula" a hitbox do inimigo.
	var from := global_position
	var to := from + velocity * delta
	var query := PhysicsRayQueryParameters2D.create(from, to, 1 | 32)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit.position
		_resolve_hit(hit.collider)
		return
	global_position = to


func _process(_delta: float) -> void:
	if _light:
		_light.energy = 1.05 + 0.35 * sin(age * 34.0) + 0.15 * sin(age * 57.0)
	queue_redraw()


func _draw() -> void:
	# Chamas em forma de gota apontando para trás (-x local), tremulando.
	var flicker := sin(age * 40.0) * 4.0 + sin(age * 63.0) * 2.5
	_flame(46.0 + flicker, 15.0, Color(0.05, 0.3, 1.0, 0.55))
	_flame(36.0 + flicker * 0.7, 11.5, Color(0.1, 0.55, 1.0, 0.8))
	_flame(26.0 + flicker * 0.4, 8.5, Color(0.35, 0.85, 1.0, 0.95))
	draw_circle(Vector2.ZERO, 13.0, Color(0.25, 0.7, 1.0, 0.9))
	draw_circle(Vector2(2, 0), 8.5, Color(0.65, 0.95, 1.0, 1.0))
	draw_circle(Vector2(3, 0), 4.5, Color(1.0, 1.0, 1.0, 1.0))


func _flame(length: float, width: float, color: Color) -> void:
	var wobble := sin(age * 47.0 + length) * width * 0.35
	var points := PackedVector2Array([
		Vector2(10, 0),
		Vector2(-length * 0.35, -width),
		Vector2(-length, wobble),
		Vector2(-length * 0.35, width),
	])
	draw_colored_polygon(points, color)


func _resolve_hit(collider: Object) -> void:
	if _hit_done:
		return
	_hit_done = true
	var enemy: Node = null
	if collider is Area2D and collider.is_in_group("enemy_hurtbox"):
		enemy = collider.get_parent()
	elif collider is Node2D and collider.is_in_group("enemy"):
		enemy = collider
	if enemy and enemy.has_method("take_damage"):
		enemy.take_damage(damage, velocity.normalized())
	_spawn_impact()
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	_resolve_hit(body)


func _on_area_entered(area: Area2D) -> void:
	_resolve_hit(area)


func _spawn_impact() -> void:
	var burst := GPUParticles2D.new()
	burst.amount = 26
	burst.lifetime = 0.4
	burst.one_shot = true
	burst.explosiveness = 0.9
	burst.global_position = global_position
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(1, 0, 0)
	mat.spread = 180.0
	mat.initial_velocity_min = 90.0
	mat.initial_velocity_max = 300.0
	mat.gravity = Vector3(0, -140, 0)
	mat.scale_min = 2.5
	mat.scale_max = 6.0
	mat.damping_min = 200.0
	mat.damping_max = 350.0
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.85, 0.97, 1.0, 1.0))
	gradient.set_color(1, Color(0.05, 0.3, 1.0, 0.0))
	gradient.add_point(0.4, Color(0.2, 0.6, 1.0, 0.9))
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	mat.color_ramp = ramp
	burst.process_material = mat
	burst.texture = _soft_dot()
	get_parent().add_child(burst)
	burst.emitting = true
	get_tree().create_timer(0.6).timeout.connect(burst.queue_free)


static var _dot_texture: Texture2D

static func _soft_dot() -> Texture2D:
	# Textura radial suave para as partículas não saírem quadradas.
	if _dot_texture:
		return _dot_texture
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 32
	tex.height = 32
	_dot_texture = tex
	return tex
