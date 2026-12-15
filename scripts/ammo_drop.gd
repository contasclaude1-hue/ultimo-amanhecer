extends Node2D
## Caixa de munição dropada por zumbi morto (60% se a pistola já foi
## desbloqueada): flutua com brilho, coletada ao passar por cima
## (+12 de reserva), some após ~20s (piscando nos últimos 3s).

var amount := 12
var weapon_id := 1
const WeaponData := preload("res://scripts/weapon_data.gd")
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
	# Caixa de munição da arma (arte do pacote) + brilho atrás.
	var key: String = WeaponData.ORDER[clampi(weapon_id, 1, 7) - 1]
	var glow := Sprite2D.new()
	glow.texture = load(
		"res://assets/efeitos/arsenal/efeito_brilho_drop_00.png")
	# Brilho centrado no item (antes offset -176 deixava o
	# brilho flutuando ~97px acima da caixa/bandagem).
	glow.offset = Vector2(0, -44)
	glow.scale = Vector2.ONE * 0.5
	glow.z_index = -1
	add_child(glow)
	var box := Sprite2D.new()
	box.texture = load("res://assets/itens/item_municao_%s_drop.png" % key)
	box.offset = Vector2(0, -176)
	box.scale = Vector2.ONE * 0.42
	add_child(box)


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
				player.add_ammo(amount, true, weapon_id)
			queue_free()
			return
	