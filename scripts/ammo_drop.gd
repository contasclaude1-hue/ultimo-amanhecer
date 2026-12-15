extends Node2D
## Caixa de munição dropada por zumbi morto (60% se a pistola já foi
## desbloqueada): flutua com brilho, coletada ao passar por cima
## (+12 de reserva), some após ~20s (piscando nos últimos 3s).

var amount := 12
var age := 0.0
var lifetime := 20.0
var player: Node2D = null
var collected := false
var _base_y := 0.0
var _label: Label


func _ready() -> void:
	add_to_group("ammo_drop")
	z_index = 3
	_base_y = global_position.y
	player = get_tree().get_first_node_in_group("player")
	_label = Label.new()
	_label.text = "+%d" % amount
	_label.position = Vector2(-16, -46)
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	add_child(_label)


func _physics_process(delta: float) -> void:
	if collected:
		return
	age += delta
	if age >= lifetime:
		queue_free()
		return
	global_position.y = _base_y + sin(age * 3.2) * 5.0
	if age > lifetime - 3.0:
		modulate.a = 0.35 if int(age * 6.0) % 2 == 0 else 1.0
	if is_instance_valid(player) and not player.get("dead"):
		var target: Vector2 = player.global_position + Vector2(0, -46)
		if global_position.distance_to(target) < 52.0:
			collected = true
			if player.has_method("add_ammo"):
				player.add_ammo(amount, true)
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	var pulse := 1.0 + 0.18 * sin(age * 5.0)
	# Brilho atrás da caixa.
	draw_circle(Vector2(0, -12), 30.0 * pulse, Color(1.0, 0.8, 0.3, 0.16))
	draw_circle(Vector2(0, -12), 20.0 * pulse, Color(1.0, 0.85, 0.4, 0.14))
	# Caixa militar verde-oliva.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-19, -26), Vector2(19, -26), Vector2(19, 2),
		Vector2(-19, 2)]), Color(0.3, 0.38, 0.2))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-21, -31), Vector2(21, -31), Vector2(19, -26),
		Vector2(-19, -26)]), Color(0.38, 0.47, 0.26))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-19, -12), Vector2(19, -12), Vector2(19, -8),
		Vector2(-19, -8)]), Color(0.2, 0.26, 0.13))
	# Três balas de latão na frente.
	for i in 3:
		var x := -11.0 + float(i) * 11.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 3, -20), Vector2(x, -25), Vector2(x + 3, -20),
			Vector2(x + 3, -14), Vector2(x - 3, -14)]),
			Color(0.9, 0.66, 0.26))
		draw_line(Vector2(x - 1, -20), Vector2(x - 1, -14),
			Color(1.0, 0.87, 0.5), 1.4)
