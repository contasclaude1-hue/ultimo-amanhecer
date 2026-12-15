extends Node
## Arsenal completo (15/12/2026): 7 armas do pacote em baús na
## ordem pistola/submetralhadora/espingarda/rifle_assalto/
## rifle_precisao/besta/improvisada, sprites armados (sem overlay),
## teclas 1-8 + roda, mira 5 direções, semi/auto, espingarda
## multi-projétil, besta sem cápsula, recarga, clique seco, munição
## por arma (baú + drop de zumbi), cura rara, F armado, combo
## desarmado e vitória ao derrotar os 9 zumbis.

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


func open_chest_at(x: float) -> void:
	teleport(Vector2(x - 20, 640))
	await frames(12)
	teleport(Vector2(x - 20, player.global_position.y))
	await tap("interact")
	await frames(75)


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(3)
	player = main.get_node("Player")
	zombies = get_tree().get_nodes_in_group("enemy")
	for z in zombies:
		z.set_physics_process(false)
		z.health = 10000  # só morre quando o teste manda
		z.global_position = Vector2(3250, 640)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1100, 300)
	motion.global_position = Vector2(1100, 300)
	Input.parse_input_event(motion)
	await frames(10)

	check(not player.has_any_weapon() and player.current_weapon == 0,
		"comeca desarmada, sem armas")
	check(main.weapon_label.text == "Desarmada",
		"HUD mostra Desarmada (%s)" % main.weapon_label.text)
	check(get_tree().get_nodes_in_group("chest").size() >= 4,
		"baus da fase 1 (dinheiro+pistola+segredo+municao)")
	await tap("weapon_8")
	await frames(3)
	check(player.current_weapon == 0, "tecla 8 sem desbloquear nao equipa")
	check(player.get("pistol") == null, "sem overlay de pistola por codigo")

	await open_chest_at(820)
	check(player.unlocked[1] and player.current_weapon == 1,
		"bau desbloqueou e equipou a pistola")
	check(player.mags[1] == 12 and player.reserves[1] == 24,
		"pistola pente 12 + 24 reserva")
	check(main.toast_label.text == "Pistola desbloqueada!",
		"mensagem de desbloqueio (%s)" % main.toast_label.text)
	check(str(player.sprite.animation).begins_with("pistola__"),
		"sprite armado do pacote (%s)" % player.sprite.animation)
	check(main.weapon_label.text == "Pistola  12 / 24",
		"HUD pistola 12 / 24 (%s)" % main.weapon_label.text)
	check(main.weapon_icon.texture != null, "HUD com icone da pistola")
	check(player.muzzle_global().x > player.global_position.x,
		"cano a frente da Luna (%s)" % str(player.muzzle_global()))

	await tap("weapon_1")
	await frames(2)
	check(player.current_weapon == 0
		and str(player.sprite.animation) == "pistola__holster",
		"tecla 1 guarda com holster (%s)" % player.sprite.animation)
	await frames(30)
	await tap("weapon_2")
	await frames(2)
	check(player.current_weapon == 1
		and str(player.sprite.animation) == "pistola__draw",
		"tecla 2 equipa com draw (%s)" % player.sprite.animation)
	await frames(30)

	var z = zombies[0]
	teleport(Vector2(500, 640))
	await frames(12)
	teleport(Vector2(500, player.global_position.y))
	z.global_position = Vector2(760, 640)
	z.health = 30
	z.dead = false
	player.aim_override = Vector2(1, -0.18)
	await tap("attack")
	await frames(20)
	check(player.mags[1] == 11, "tiro gastou 1 do pente")
	check(z.health == 15, "tiro no corpo causou 15 (30 -> %d)" % z.health)
	check(get_tree().get_nodes_in_group("casing").size() >= 1,
		"capsula ejetada existe")
	var shots0: int = player.shots_fired
	Input.action_press("attack")
	await frames(70)
	Input.action_release("attack")
	check(player.shots_fired == shots0 + 1,
		"pistola semiautomatica: segurar = 1 tiro")

	player.aim_override = Vector2(0.15, -1.0)
	player.fire_timer = 0.0
	await tap("attack")
	await frames(2)
	check(str(player.sprite.animation) in
		["pistola__fire_cima", "pistola__aim_cima"],
		"mira vertical usa pose cima (%s)" % player.sprite.animation)
	await frames(20)

	player.aim_override = Vector2(1, -0.2)
	await tap("reload")
	await frames(10)
	check(player.reload_timer > 0.0
		and str(player.sprite.animation) == "pistola__reload",
		"R recarrega com animacao armada")
	await frames(80)
	check(player.mags[1] == 12, "recarga repoe pente (%d)" % player.mags[1])
	player.mags[1] = 3
	await tap("reload")
	await frames(10)
	player.invincible_timer = 0.0
	player.health = 100
	player.take_damage(10, player.global_position + Vector2(60, 0))
	check(player.reload_timer <= 0.0 and player.mags[1] == 3,
		"dano cancela a recarga sem repor")
	await frames(40)
	player.health = 100

	player.mags[1] = 0
	player.reserves[1] = 0
	player.fire_timer = 0.0
	var dry0: int = player.dry_fires
	await tap("attack")
	await frames(3)
	check(player.dry_fires == dry0 + 1, "pente vazio = clique seco")
	check(str(player.sprite.animation) == "pistola__dry_fire",
		"pose dry_fire do pacote (%s)" % player.sprite.animation)
	check(main.toast_label.text.contains("Sem munição"),
		"aviso sem municao (%s)" % main.toast_label.text)

	player.unlock_weapon(2)  # loja/baú secreto na campanha
	await frames(5)
	check(player.current_weapon == 2 and player.mags[2] == 30,
		"submetralhadora desbloqueada pente 30")
	teleport(Vector2(500, 640))
	await frames(12)
	player.aim_override = Vector2(1, -0.1)
	var shots1: int = player.shots_fired
	Input.action_press("attack")
	await frames(36)
	Input.action_release("attack")
	check(player.shots_fired >= shots1 + 4,
		"submetralhadora automatica (%d tiros em 0,6s)"
		% (player.shots_fired - shots1))
	check(str(player.sprite.animation).begins_with("submetralhadora__aim")
		or str(player.sprite.animation) == "submetralhadora__idle",
		"sub sem fire_*: usa aim_* (%s)" % player.sprite.animation)

	player.unlock_weapon(3)
	await frames(5)
	check(player.current_weapon == 3 and player.mags[3] == 6,
		"espingarda desbloqueada pente 6")
	teleport(Vector2(500, 640))
	await frames(12)
	player.aim_override = Vector2(1, -0.55)
	player.fire_timer = 0.0
	await tap("attack")
	await frames(1)
	check(get_tree().get_nodes_in_group("bullet").size() >= 5,
		"espingarda dispara multiplos projeteis (%d)"
		% get_tree().get_nodes_in_group("bullet").size())
	await frames(30)

	player.unlock_weapon(6)
	await frames(40)
	check(player.current_weapon == 6 and player.mags[6] == 1,
		"besta desbloqueada pente 1")
	for c in get_tree().get_nodes_in_group("casing"):
		c.queue_free()
	await frames(3)
	var casings0 := get_tree().get_nodes_in_group("casing").size()
	player.aim_override = Vector2(1, -0.1)
	player.fire_timer = 0.0
	await tap("attack")
	await frames(2)
	check(player.last_bullet != null and player.last_bullet.bolt,
		"besta dispara virote visivel")
	check(absf(player.last_bullet.velocity.length() - 900.0) < 1.0,
		"virote mais lento (900px/s)")
	check(get_tree().get_nodes_in_group("casing").size() == casings0,
		"besta nao ejeta capsula")
	await frames(20)

	for id in [4, 5, 7]:
		player.unlock_weapon(id)
	for n in range(1, 9):
		await tap("weapon_%d" % n)
		await frames(28)
		check(player.current_weapon == n - 1,
			"tecla %d equipa arma %d" % [n, n - 1])
	player.cycle_weapon(1)
	await frames(28)
	check(player.current_weapon == 0, "roda cicla de volta p/ desarmada")
	player.cycle_weapon(-1)
	await frames(28)
	check(player.current_weapon == 7, "roda p/ tras vai p/ improvisada")

	await tap("weapon_2")
	await frames(28)
	player.reserves[1] = 0
	await open_chest_at(1700)
	check(player.reserves[1] == 24,
		"bau de municao +24 pistola (reserva %d)" % player.reserves[1])

	var z2 = zombies[1]
	z2.drop_roll_override = 0.1
	z2.health = 15
	z2.dead = false
	teleport(Vector2(1900, 640))
	await frames(12)
	teleport(Vector2(1900, player.global_position.y))
	z2.global_position = Vector2(2150, 640)
	player.mags[1] = 12
	player.fire_timer = 0.0
	player.aim_override = Vector2(1, -0.25)
	await tap("attack")
	await frames(110)
	var drops := get_tree().get_nodes_in_group("ammo_drop")
	check(drops.size() >= 1 and drops[0].weapon_id == 1,
		"zumbi dropou caixa da pistola")
	var reserve2: int = player.reserves[1]
	if drops.size() >= 1:
		teleport(Vector2(drops[0].global_position.x, 640))
		await frames(20)
		check(player.reserves[1] == reserve2 + 12,
			"caixa coletada +12 (%d -> %d)"
			% [reserve2, player.reserves[1]])

	player.health = 50
	var heal := Node2D.new()
	heal.set_script(load("res://scripts/heal_drop.gd"))
	heal.amount = 25
	heal.global_position = player.global_position + Vector2(0, -46)
	main.add_child(heal)
	await frames(10)
	check(player.health == 75, "bandagem curou +25 (%d)" % player.health)
	player.health = 100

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
	check(z3.health < hp3, "F soca mesmo armada (%d -> %d)"
		% [hp3, z3.health])
	await tap("weapon_1")
	await frames(28)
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
		"combo desarmada soco/soco/chute = 30 (%d -> %d)"
		% [hp4, z3.health])

	teleport(Vector2(300, 640))
	await frames(10)
	for zz in zombies:
		if is_instance_valid(zz) and not zz.dead:
			zz.health = 1
			zz.take_damage(9999, Vector2(1, 0))
	await frames(240)
	check(main.victory_shown, "vitoria ao derrotar os 9 zumbis")

	print("RESULT: ", "ALL PASS" if failures.is_empty()
		else "FAILURES %s" % str(failures))
	get_tree().quit(0 if failures.is_empty() else 1)
