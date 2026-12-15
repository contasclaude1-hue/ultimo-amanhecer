extends Area2D
## Essência solta pelo zumbi ao morrer: voa até a Luna e é coletada.

var player: Node2D = null
var age := 0.0
var velocity := Vector2.ZERO


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	velocity = Vector2(randf_range(-60.0, 60.0), -160.0)
	player = get_tree().get_first_node_in_group("player")
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/itens/item_essencia_drop.png")
	spr.offset = Vector2(0, -176)
	spr.scale = Vector2.ONE * 0.30
	add_child(spr)


func _physics_process(delta: float) -> void:
	age += delta
	if age < 0.35:
		velocity.y += 500.0 * delta
		position += velocity * delta
	elif is_instance_valid(player):
		var target: Vector2 = player.global_position + Vector2(0, -50)
		var to_target := target - global_position
		if to_target.length() < 36.0:
			if player.has_method("add_essence"):
				player.add_essence(1)
			queue_free()
			return
		velocity = velocity.lerp(to_target.normalized() * 620.0, 8.0 * delta)
		position += velocity * delta
	queue_redraw()


func _draw() -> void:
	var pulse := 1.0 + 0.25 * sin(age * 10.0)
	draw_circle(Vector2.ZERO, 13.0 * pulse, Color(0.4, 1.0, 0.75, 0.25))
	draw_circle(Vector2.ZERO, 7.0 * pulse, Color(0.55, 1.0, 0.8, 0.95))
	draw_circle(Vector2.ZERO, 3.0, Color(1, 1, 1, 1))
