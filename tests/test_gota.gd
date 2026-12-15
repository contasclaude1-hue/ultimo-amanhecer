extends Node
## Regressão: gota gigante no céu (goteira do hospital vazando
## para o tutorial) + brilho de drop flutuando acima do item.

var failures: Array[String] = []
var main: Node2D


func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failures.append(label)
		print("FAIL: ", label)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func load_phase(n: int) -> void:
	if is_instance_valid(main):
		main.queue_free()
		await frames(5)
	main = load("res://scenes/main.tscn").instantiate()
	main.phase = n
	main.start_with_menu = false
	add_child(main)
	await frames(6)


func ambient_sprites() -> Array:
	var out: Array = []
	for c in main.get_children():
		if c is AnimatedSprite2D and c.sprite_frames \
				and c.sprite_frames.has_animation("fx"):
			var tex: Texture2D = c.sprite_frames.get_frame_texture("fx", 0)
			if tex and "efeito_ambiente_" in tex.resource_path:
				out.append([tex.resource_path, c])
	return out


func _ready() -> void:
	# Tutorial (cidade): nenhuma goteira/lâmpada de hospital.
	await load_phase(0)
	var bad := 0
	for e in ambient_sprites():
		if "goteira" in e[0] or "lampada_fria" in e[0]:
			bad += 1
	check(bad == 0, "tutorial sem goteira de hospital no ceu")
	# Fase 1 idem.
	await load_phase(1)
	bad = 0
	for e in ambient_sprites():
		if "goteira" in e[0]:
			bad += 1
	check(bad == 0, "fase 1 sem goteira")
	# Hospital: goteira pequena, base no chão (y<=645), não no céu.
	await load_phase(2)
	var drips: Array = []
	for e in ambient_sprites():
		if "goteira" in e[0]:
			drips.append(e[1])
	check(drips.size() == 3, "hospital tem 3 goteiras (%d)" % drips.size())
	for d in drips:
		# conteúdo até y=184 num sprite 192 (centro 96)
		var bottom: float = d.position.y + 88.0 * d.scale.y
		check(d.scale.x <= 0.5 and bottom > 630.0 and bottom <= 645.0,
			"goteira discreta no chao escala=%.2f base=%.0f"
			% [d.scale.x, bottom])
	# Poeira/folhas não gigantes nem flutuando alto.
	for n in [0, 1, 2, 3]:
		await load_phase(n)
		var ok := true
		for e in ambient_sprites():
			if "poeira" in e[0] or "folhas" in e[0]:
				if e[1].scale.x > 1.0:
					ok = false
		check(ok, "fase %d poeira/folhas escala <= 1.0" % n)
	# Brilho dos drops centrado no item.
	for script_path in ["res://scripts/ammo_drop.gd",
			"res://scripts/heal_drop.gd"]:
		var drop := Node2D.new()
		drop.set_script(load(script_path))
		drop.global_position = Vector2(500, 606)
		main.add_child(drop)
		await frames(2)
		var glow: Sprite2D = null
		for c in drop.get_children():
			if c is Sprite2D and c.texture \
					and "brilho_drop" in c.texture.resource_path:
				glow = c
		var glow_center_y: float = glow.global_position.y \
			+ glow.offset.y * glow.scale.y
		check(absf(glow_center_y - (606.0 - 24.0)) < 6.0,
			"%s brilho centrado no item (y=%.0f)"
			% [script_path.get_file(), glow_center_y])
		drop.queue_free()
		await frames(2)
	# Laser: nunca desarmada/sem mirar; só armada mirando.
	await load_phase(0)
	var player: Node2D = main.get_node("Player")
	await frames(3)
	check(player.current_weapon == 0 and not player.laser_visible_now(),
		"laser oculto desarmada no tutorial")
	player.unlock_weapon(1)
	player.equip_weapon(1)
	await frames(3)
	check(not player.laser_visible_now(),
		"laser oculto armada sem mirar (idle)")
	Input.action_press("attack")
	await frames(3)
	check(player.laser_visible_now(),
		"laser visivel armada mirando (clique segurado)")
	Input.action_release("attack")
	player._aim_hold_timer = 0.0
	player._shoot_anim_timer = 0.0
	await frames(3)
	check(not player.laser_visible_now(),
		"laser some ao parar de mirar")
	# Splash/espuma da agua: pequeno e na superficie, nao no ceu.
	var foam_ok := true
	for c in main.get_children():
		if c is Sprite2D and c.texture \
				and "agua_espuma" in c.texture.resource_path:
			if c.scale.x > 0.65 or c.position.y < 640.0:
				foam_ok = false
	check(foam_ok, "espuma da agua pequena e na superficie")
	if failures.is_empty():
		print("ALL PASS")
	else:
		print("FAILURES: ", failures)
	get_tree().quit(0 if failures.is_empty() else 1)
