extends Area2D
## Esfera de energia da cura — projétil da magia principal da Luna.

var velocity := Vector2.ZERO
var damage := 10
var life := 1.2


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1 | 4  # mundo + inimigos
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 12.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	# Partículas simples de rastro brilhante.
	var particles := GPUParticles2D.new()
	particles.amount = 14
	particles.lifetime = 0.35
	particles.local_coords = false
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(-1, 0, 0)
	mat.spread = 35.0
	mat.initial_velocity_min = 30.0
	mat.initial_velocity_max = 80.0
	mat.gravity = Vector3.ZERO
	mat.scale_min = 2.0
	mat.scale_max = 4.0
	mat.color = Color(0.35, 1.0, 0.85, 0.7)
	particles.process_material = mat
	add_child(particles)


func launch(direction: Vector2, speed: float) -> void:
	velocity = direction.normalized() * speed
	rotation = velocity.angle()


func _physics_process(delta: float) -> void:
	position += velocity * delta
	life -= delta
	if life <= 0.0:
		queue_free()


func _draw() -> void:
	# Brilho externo + núcleo claro (verde-azulado da cura).
	draw_circle(Vector2.ZERO, 16.0, Color(0.2, 0.95, 0.8, 0.25))
	draw_circle(Vector2.ZERO, 10.0, Color(0.3, 1.0, 0.85, 0.85))
	draw_circle(Vector2.ZERO, 5.0, Color(0.9, 1.0, 0.97, 1.0))


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage") and body.is_in_group("enemy"):
		body.take_damage(damage, velocity.normalized())
	queue_free()
