extends Node
## Sistema de armas (15/12/2026): início desarmada sem mana, baú de
## pistola desbloqueia (pente 12 + 24 reserva), teclas 1/2, clique
## atira gastando munição e acertando zumbi (corpo e cabeça, dano 15),
## semiautomático, R recarrega, pente vazio não atira (clique seco),
## baú de munição +24, drop de zumbi +12 coletável, F = soco armada,
## combo corpo a corpo continua (regressão).

var failures: Array[String] = []
var player: Node2D
var main: Node2D
var zombies: Array = []


func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failures.append(label)
		print("FAIL: ", label)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func tap(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	Input.action_release(action)


func teleport(pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(3)
	player = main.get_node("Player")
	zombies = get_tree().get_nodes_in_group("enemy")
	for z in zombies:
		z.set_physics_process(false)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1100, 300)
	motion.global_position = Vector2(1100, 300)
	Input.parse_input_event(motion)
	await frames(10)

	# --- Início: desarmada, sem mana, HUD sem barra de mana ---
	check(not player.has_pistol and player.current_weapon == 0,
		"comeca desarmada, sem pistola")
	check(player.get("mana") == null, "sem mana no jogador")
	check(main.get("mana_bar") == null, "HUD sem barra de mana")
	check(main.weapon_label.text == "Desarmada",
		"HUD mostra Desarmada (%s)" % main.weapon_label.text)
	check(get_tree().get_nodes_in_group("chest").size() == 4,
		"4 baus na fase (essencia/pistola/2x municao)")
	await tap("weapon_2")
	await frames(3)
	check(player.current_weapon == 0, "tecla 2 sem pistola nao equipa nada")

	# --- Baú de pistola (x=820) desbloqueia ---
	teleport(Vector2(800, 640))
	await frames(12)
	teleport(Vector2(800, player.global_position.y))
	await tap("interact")
	await frames(60)
	check(player.has_pistol, "bau desbloqueou a pistola")
	check(player.current_weapon == 1, "pistola equipada ao desbloquear")
	check(player.ammo_mag == 12 and player.ammo_reserve == 24,
		"pente cheio + 24 reserva (%d/%d)" % [player.ammo_mag, player.ammo_reserve])
	check(main.toast_label.text == "Pistola desbloqueada!",
		"mensagem de desbloqueio (%s)" % main.toast_label.text)
	check(player.pistol.visible, "pistola visivel na mao")
	# Correção visual 15/12: pistola de mão (~27px, não um canhão),
	# empunhadura ancorada na mão do quadro atual, mira limitada.
	check(player.pistol.scale == Vector2.ONE,
		"pistola em escala 1 (%s)" % str(player.pistol.scale))
	check(player.pistol.LENGTH_PX >= 22.0 and player.pistol.LENGTH_PX <= 28.0,
		"comprimento de pistola de mao (%.0fpx)" % player.pistol.LENGTH_PX)
	check(player.pistol.position.distance_to(player._hand_anchor()) < 2.0,
		"empunhadura na mao (%s vs %s)" % [str(player.pistol.position),
			str(player._hand_anchor())])
	player.aim_override = Vector2(0.15, -1.0)  # mira quase vertical
	var clamped: Vector2 = player._aim_direction()
	check(absf(clamped.angle()) <= deg_to_rad(56.0),
		"mira limitada a +-55 graus (%.0f)" % rad_to_deg(clamped.angle()))
	player.aim_override = Vector2.ZERO
	check(main.weapon_label.text == "Pistola  12 / 24",
		"HUD municao 12 / 24 (%s)" % main.weapon_label.text)

	# --- Teclas 1/2 trocam de arma ---
	await tap("weapon_1")
	await frames(3)
	check(player.current_weapon == 0 and not player.pistol.visible,
		"tecla 1 guarda a pistola")
	await tap("weapon_2")
	await frames(3)
	check(player.current_weapon == 1 and player.pistol.visible,
		"tecla 2 equipa a pistola")

	# --- Atirar: gasta munição, acerta corpo (15) e cabeça (15) ---
	var z = zombies[0]
	teleport(Vector2(500, 640))
	await frames(12)
	teleport(Vector2(500, player.global_position.y))
	z.global_position = Vector2(760, 640)
	z.health = 30
	z.dead = false
	player.aim_override = Vector2(1, -0.18)  # peito do zumbi
	var mag0: int = player.ammo_mag
	await tap("attack")
	await frames(20)
	check(player.ammo_mag == mag0 - 1, "tiro gastou 1 do pente")
	check(z.health == 15, "tiro no corpo causou 15 (30 -> %d)" % z.health)
	check(get_tree().get_nodes_in_group("casing").size() >= 1,
		"capsula ejetada existe")
	player.aim_override = Vector2(1, -0.21)  # cabeça
	await frames(20)
	await tap("attack")
	await frames(20)
	check(z.dead or z.health <= 0,
		"segundo tiro (cabeca) matou: 2 tiros de 15 (vida %d)" % z.health)
	await frames(150)  # animacao de morte completa antes do drop
	check(player.essence >= 1, "essencia coletada ao matar (%d)" % player.essence)

	# --- Semiautomático: segurar o clique não metralha ---
	player.aim_override = Vector2(1, -0.3)
	var shots0: int = player.shots_fired
	Input.action_press("attack")
	await frames(70)  # >1s segurando
	Input.action_release("attack")
	check(player.shots_fired == shots0 + 1,
		"segurar clique = 1 tiro (%d -> %d)" % [shots0, player.shots_fired])

	# --- R recarrega repõe o pente ---
	var mag_before: int = player.ammo_mag
	var reserve_before: int = player.ammo_reserve
	await tap("reload")
	await frames(10)
	check(player.reload_timer > 0.0, "R iniciou a recarga")
	await frames(80)
	check(player.ammo_mag == 12, "recarga repoe pente (%d -> %d)"
		% [mag_before, player.ammo_mag])
	check(player.ammo_reserve == reserve_before - (12 - mag_before),
		"reserva descontada (%d -> %d)" % [reserve_before, player.ammo_reserve])

	# --- Recarga cancela com dano ---
	player.ammo_mag = 3
	await tap("reload")
	await frames(10)
	check(player.reload_timer > 0.0, "recarga em andamento p/ cancelar")
	player.invincible_timer = 0.0
	player.health = 100
	player.take_damage(10, player.global_position + Vector2(60, 0))
	check(player.reload_timer <= 0.0 and player.ammo_mag == 3,
		"dano cancela a recarga sem repor")
	await frames(40)
	player.health = 100

	# --- Pente vazio: clique seco, não atira ---
	player.ammo_mag = 0
	player.ammo_reserve = 0
	player.fire_timer = 0.0
	var dry0: int = player.dry_fires
	var shots1: int = player.shots_fired
	await tap("attack")
	await frames(10)
	check(player.dry_fires == dry0 + 1 and player.shots_fired == shots1,
		"pente vazio = clique seco, sem tiro")
	check(main.toast_label.text.contains("Sem munição"),
		"aviso sem municao (%s)" % main.toast_label.text)
	await tap("reload")
	await frames(5)
	check(player.reload_timer <= 0.0, "R sem reserva nao recarrega")

	# --- Baú de munição (x=1700): +24 ---
	teleport(Vector2(1680, 640))
	await frames(12)
	teleport(Vector2(1680, player.global_position.y))
	await tap("interact")
	await frames(60)
	check(player.ammo_reserve == 24,
		"bau de municao deu +24 (reserva %d)" % player.ammo_reserve)
	check(main.toast_label.text == "+24 munição",
		"mensagem +24 municao (%s)" % main.toast_label.text)

	# --- Drop de zumbi: 60% caixa +12 coletável ao passar ---
	var z2 = zombies[1]
	z2.drop_roll_override = 0.1  # força cair no 60%
	z2.health = 15
	z2.dead = false
	teleport(Vector2(1900, 640))
	await frames(12)
	teleport(Vector2(1900, player.global_position.y))
	z2.global_position = Vector2(2150, 640)
	player.ammo_mag = 12
	player.fire_timer = 0.0
	player.aim_override = Vector2(1, -0.25)
	await tap("attack")
	await frames(100)  # morte completa antes de dropar
	var drops := get_tree().get_nodes_in_group("ammo_drop")
	check(drops.size() >= 1, "zumbi morto dropou caixa de municao")
	var reserve2: int = player.ammo_reserve
	if drops.size() >= 1:
		teleport(Vector2(drops[0].global_position.x, 640))
		await frames(20)
		check(player.ammo_reserve == reserve2 + 12,
			"caixa coletada ao passar +12 (%d -> %d)"
			% [reserve2, player.ammo_reserve])

	# --- F = soco mesmo armada; combo desarmada (regressão) ---
	var z3 = zombies[2]
	z3.health = 500
	z3.dead = false
	teleport(Vector2(500, 640))
	await frames(12)
	teleport(Vector2(500, player.global_position.y))
	z3.global_position = player.global_position + Vector2(75, 0)
	player.aim_override = Vector2.ZERO
	var hp3: int = z3.health
	await tap("melee_f")
	await frames(35)
	check(z3.health < hp3, "F soca mesmo com pistola equipada (%d -> %d)"
		% [hp3, z3.health])
	await tap("weapon_1")
	await frames(3)
	z3.global_position = player.global_position + Vector2(75, 0)
	z3.stagger_timer = 0.0
	var hp4: int = z3.health
	for golpe in 3:
		await tap("attack")
		await frames(34)
		if is_instance_valid(z3) and not z3.dead:
			z3.global_position = player.global_position + Vector2(75, 0)
			z3.stagger_timer = 0.0
	await frames(20)
	check(z3.health <= hp4 - 30,
		"combo desarmada soco/soco/chute = 30 (%d -> %d)" % [hp4, z3.health])

	print("RESULT: ", "ALL PASS" if failures.is_empty()
		else "FAILURES %s" % str(failures))
	get_tree().quit(0 if failures.is_empty() else 1)
