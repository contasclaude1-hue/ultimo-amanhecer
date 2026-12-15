extends Node
## Mega atualização: 8 fases, campanha/persistência, loja,
## laser, soco/tiro agachado, barra HP, muzzle na frente.

var failures: Array[String] = []
var main: Node2D
var player: Node2D
const Campaign := preload("res://scripts/campaign.gd")


func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failures.append(label)
		print("FAIL: ", label)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func load_phase(n: int, campaign := false) -> void:
	if is_instance_valid(main):
		main.queue_free()
		await frames(5)
	main = load("res://scenes/main.tscn").instantiate()
	main.phase = n
	main.start_with_menu = false
	if campaign:
		main.set_meta("campaign", true)
	add_child(main)
	await frames(6)
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)


func _ready() -> void:
	# --- 8 fases carregam com objetivo/saída/checkpoint/loja ---
	for n in range(1, 9):
		await load_phase(n)
		check(main.phase_title.begins_with("Fase %d" % n)
			and main.exit_x > 0.0
			and main.zombies_remaining >= 5
			and main.chests.size() >= 3,
			"fase %d: %s zumbis=%d baus=%d saida=%.0f" % [
				n, main.phase_title, main.zombies_remaining,
				main.chests.size(), main.exit_x])
		var surfaces: Array = main.grounds + main.platforms
		var ok := true
		for c in main.chest_defs:
			var on_s := false
			for r in surfaces:
				if absf(c[2].y - r.position.y) < 2.0 \
						and c[2].x >= r.position.x - 60.0 \
						and c[2].x <= r.position.x + r.size.x + 60.0:
					on_s = true
			if not on_s:
				ok = false
		check(ok, "fase %d: baus sobre superficies" % n)
		check(main.checkpoint_pos.x > main.world_left
			and main.shop_pos.x < main.world_right,
			"fase %d: checkpoint/loja dentro do mapa" % n)

	# --- persistência: fechar/reabrir simulado, sem duplicar ---
	Campaign.save_path = "user://campanha_teste_mega.json"
	Campaign.delete_save()
	await load_phase(1, true)
	player.money = 500
	player.bandages = 3
	player.unlock_weapon(1)
	await frames(3)
	main.activate_checkpoint()
	main._save_campaign()
	var saved := Campaign.load_state()
	check(int(saved["money"]) == 500
		and bool(saved["unlocked"][1])
		and int(saved["checkpoint_phase"]) == 1,
		"save grava dinheiro/arma/checkpoint")
	await load_phase(1, true)  # reabrir
	check(player.money == 500 and player.unlocked[1]
		and player.bandages == 3 and main.checkpoint_active,
		"reabrir restaura inventario e checkpoint (%d)" % player.money)

	# --- loja: comprar arma/melhoria, sem dinheiro nao compra ---
	main.phase = 2
	player.money = 200
	main._shop_buy(1)  # submetralhadora $180, libera fase 2
	check(player.unlocked[2] and player.money == 20,
		"loja: submetralhadora $180 (restou %d)" % player.money)
	main._shop_buy(2)  # espingarda $260 sem dinheiro
	check(not player.unlocked[3] and player.money == 20,
		"loja: sem dinheiro nao compra")
	player.money = 1000
	main._shop_buy(10)  # melhoria vida $150
	check(player.max_health == 125 and player.money == 850,
		"loja: melhoria vida +25 (max %d)" % player.max_health)

	# --- muzzle na frente nas 7 armas, direita/esquerda/diagonal ---
	await load_phase(1)
	player.global_position = Vector2(600, 640)
	await frames(10)
	for wid in range(1, 8):
		player.unlock_weapon(wid)
		await frames(2)
		for dirv in [Vector2(1, 0), Vector2(-1, 0),
				Vector2(1, -1), Vector2(-1, 1)]:
			player.aim_override = dirv
			player.facing = 1 if dirv.x > 0 else -1
			await frames(2)
			var m: Vector2 = player.muzzle_global()
			check((m.x - player.global_position.x) * dirv.x > 5.0,
				"arma %d mira %s: cano na frente (dx=%.0f)" % [
					wid, str(dirv), m.x - player.global_position.x])

	# --- laser: direcao da mira e encurta no obstaculo ---
	player.equip_weapon(1)
	player.aim_override = Vector2(1, 0)
	Input.action_press("attack")  # laser so mirando de verdade
	await frames(4)
	check(player._laser.visible
		and player.laser_end_global.x > player.global_position.x + 100.0,
		"laser aponta p/ direita (fim %.0f)" % player.laser_end_global.x)
	var wall := StaticBody2D.new()
	wall.position = player.global_position + Vector2(220, -80)
	var shp := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20, 200)
	shp.shape = rect
	wall.add_child(shp)
	main.add_child(wall)
	await frames(4)
	check(player.laser_end_global.x < player.global_position.x + 240.0,
		"laser encurta no obstaculo (fim %.0f)" % player.laser_end_global.x)
	wall.queue_free()
	Input.action_release("attack")
	player._aim_hold_timer = 0.0
	player._shoot_anim_timer = 0.0
	player.equip_weapon(0)
	await frames(3)
	check(not player._laser.visible, "laser some desarmada")

	# --- soco agachado acerta rastejante; tiro agachado gasta ---
	var z = get_tree().get_nodes_in_group("enemy")[0]
	z.global_position = player.global_position + Vector2(70, 0)
	z.health = 30
	z.dead = false
	player.aim_override = Vector2(1, 0)
	Input.action_press("crouch")
	await frames(6)
	check(player.crouching, "agachada com S")
	var hp0: int = z.health
	player._start_attack()
	check(player.attack_crouched, "soco agachado marcado")
	await frames(40)
	check(z.health < hp0, "soco agachado acerta (%d->%d)" % [hp0, z.health])
	player.equip_weapon(1)
	await frames(3)
	player.mags[1] = 12
	player.fire_timer = 0.0
	var mag0: int = player.mags[1]
	check(player.try_fire() and player.mags[1] == mag0 - 1,
		"tiro agachado gasta municao")
	check(player.muzzle_global().y > player.global_position.y - 90.0,
		"cano agachado mais baixo (y=%.0f)" % player.muzzle_global().y)
	Input.action_release("crouch")

	# --- barra HP: metade apos dano, some na morte ---
	z.health = 30
	z.max_health = 30
	z.dead = false
	z.take_damage(15, Vector2(1, 0))
	check(absf(z.hp_fraction() - 0.5) < 0.01 and z.hp_bar_bg.visible,
		"barra HP metade e visivel (%.2f)" % z.hp_fraction())
	z.take_damage(99, Vector2(1, 0))
	check(z.dead and not z.hp_bar_bg.visible, "barra HP some na morte")

	Campaign.delete_save()
	Campaign.save_path = Campaign.SAVE_PATH
	if failures.is_empty():
		print("RESULT: ALL PASS")
	else:
		print("RESULT: FAILURES ", failures)
	get_tree().quit(0 if failures.is_empty() else 1)
