extends Node2D
## Cura dropada por zumbi morto (raro): bandagem +25 ou kit médico
## +50, arte do pacote Arsenal, coletada ao passar por cima,
## some após ~20s (piscando nos últimos 3s).

var amount := 25
var kit := false
var age := 0.0
var lifetime := 20.0
var player: Node2D = null
var collected := false
var _base_y := 0.0


func _ready() -> void:
	add_to_group("heal_drop")
	z_index = 3
	_base_y = global_position.y
	player = get_tree().get_first_node_in_group("player")
	var glow := Sprite2D.new()
	glow.texture = load(
		"res://assets/efeitos/arsenal/efeito_brilho_drop_01.png")
	# Brilho centrado no item (antes offset -176 deixava o
	# brilho flutuando ~97px acima da caixa/bandagem).
	glow.offset = Vector2(0, -44)
	glow.scale = Vector2.ONE * 0.5
	glow.z_index = -1
	add_child(glow)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/itens/item_%s_drop.png" %
		("kit_medico" if kit else "bandagem"))
	spr.offset = Vector2(0, -176)
	spr.scale = Vector2.ONE * 0.42
	add_child(spr)
	var label := Label.new()
	label.text = "+%d vida" % amount
	label.position = Vector2(-26, -58)
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.65, 1.0, 0.75))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	add_child(label)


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
			if player.has_method("add_heal"):
				player.add_heal(amount)
			queue_free()
