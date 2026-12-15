extends Node

var failures: Array[String] = []

func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failures.append(label)
		print("FAIL: ", label)

func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var player = main.get_node("Player")
	var zombies = get_tree().get_nodes_in_group("enemy")
	check(zombies.size() == 9, "9 zumbis presentes (%d)" % zombies.size())
	var zombie = zombies[0]

	# Animacao de andar avanca (nao travada).
	var sprite: AnimatedSprite2D = zombie.get_node("AnimatedSprite2D")
	var frames_seen := {}
	for i in 36:
		await get_tree().physics_frame
		frames_seen[sprite.frame] = true
	check(sprite.is_playing() and frames_seen.size() >= 3,
		"animacao andar do zumbi avanca (%d quadros distintos em 0.6s)" % frames_seen.size())

	# Congela o deslocamento para mirar com precisao.
	zombie.speed_factor = 0.0
	zombie.global_position = Vector2(950, 640)
	player.global_position = Vector2(500, 640)
	await get_tree().physics_frame
	await get_tree().physics_frame

	# Tiros na cabeca, tronco e pernas devem acertar.
	var heights := {"cabeca": -158.0, "tronco": -95.0, "pernas": -25.0}
	for part in heights:
		zombie.health = 30
		zombie.stagger_timer = 0.0
		var before: int = zombie.health
		_fire(Vector2(650, 640 + heights[part]))
		await _wait(0.6)
		check(zombie.health == before - 15,
			"bala na %s acerta dano 15 (vida %d -> %d)" % [part, before, zombie.health])

	# Pistola desbloqueada: clique atira e gasta municao do pente.
	player.unlock_pistol()
	player.fire_timer = 0.0
	player.aim_override = Vector2.RIGHT
	Input.action_press("attack")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("attack")
	check(player.ammo_mag == 11, "tiro gastou municao (pente %d)" % player.ammo_mag)
	player.equip_weapon(0)
	player.aim_override = Vector2.ZERO

	# Morte do zumbi solta essencia coletavel.
	zombie.health = 15
	zombie.stagger_timer = 0.0
	var essence_before: int = player.essence
	_fire(Vector2(650, 640 - 95))
	await _wait(4.0)  # morte completa (1s) + essencia voando
	check(player.essence > essence_before,
		"zumbi morreu e essencia foi coletada (%d -> %d)" % [essence_before, player.essence])

	# Corrida da Luna continua funcionando e animacao avanca.
	player.global_position = Vector2(300, 620)
	await get_tree().physics_frame
	var x0: float = player.global_position.x
	var run_frames := {}
	Input.action_press("move_right")
	for i in 45:
		await get_tree().physics_frame
		run_frames[player.get_node("AnimatedSprite2D").frame] = true
	Input.action_release("move_right")
	check(player.global_position.x - x0 > 120.0,
		"Luna correu %.0fpx em 0.75s" % (player.global_position.x - x0))
	check(run_frames.size() >= 3, "animacao corrida avanca (%d quadros)" % run_frames.size())

	if failures.is_empty():
		print("TODOS OS TESTES PASSARAM")
	else:
		print("FALHAS: ", failures)
	get_tree().quit(0 if failures.is_empty() else 1)

func _fire(from: Vector2) -> void:
	var bullet := Node2D.new()
	bullet.set_script(load("res://scripts/bullet.gd"))
	bullet.global_position = from
	add_child(bullet)
	bullet.launch(Vector2.RIGHT, 15)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
