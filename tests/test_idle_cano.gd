extends Node
## Testes: idle fluido (8 quadros, pés fixos, sem salto idle<->corrida)
## e controles novos (clique = cano sem mana; F = magia com mana).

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
	var sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
	# Longe dos zumbis para não apanhar durante o teste de idle.
	player.global_position = Vector2(300, 620)
	for i in 30:
		await get_tree().physics_frame
	check(sprite.animation == "idle", "parada usa animacao idle (%s)" % sprite.animation)
	check(sprite.sprite_frames.get_frame_count("idle") == 8,
		"idle tem 8 quadros (%d)" % sprite.sprite_frames.get_frame_count("idle"))

	# Ciclo completo: quadros avancam e voltam, pes fixos.
	var pos0: Vector2 = player.global_position
	var frames_seen := {}
	var max_drift := 0.0
	var sprite_y_min := 999.0
	var sprite_y_max := -999.0
	for i in 90:  # 1.5s > ciclo de 1s a 8fps
		await get_tree().physics_frame
		frames_seen[sprite.frame] = true
		max_drift = maxf(max_drift, player.global_position.distance_to(pos0))
		sprite_y_min = minf(sprite_y_min, sprite.position.y)
		sprite_y_max = maxf(sprite_y_max, sprite.position.y)
	check(frames_seen.size() == 8, "idle cicla pelos 8 quadros (%d vistos)" % frames_seen.size())
	check(max_drift < 2.0, "Luna parada nao anda (desvio max %.2fpx)" % max_drift)
	check(sprite_y_max - sprite_y_min > 0.5 and sprite_y_max - sprite_y_min < 6.0,
		"micro-movimento de respiracao presente e sutil (%.2fpx)" % (sprite_y_max - sprite_y_min))

	# idle -> corrida -> idle sem salto de posicao do sprite.
	var y_before: float = sprite.position.y
	Input.action_press("move_right")
	await get_tree().physics_frame
	var jump1 := absf(sprite.position.y - y_before)
	for i in 40:
		await get_tree().physics_frame
	check(sprite.animation == "run", "correndo usa animacao run")
	Input.action_release("move_right")
	for i in 50:
		await get_tree().physics_frame
	check(sprite.animation == "idle", "parou e voltou ao idle (%s)" % sprite.animation)
	check(jump1 < 3.0, "sem salto de sprite idle->corrida (%.2fpx)" % jump1)

	# --- Controles novos ---
	var zombies = get_tree().get_nodes_in_group("enemy")
	var zombie = zombies[0]
	zombie.speed_factor = 0.0
	# Zumbi na frente da Luna, ao alcance do cano.
	player.global_position = Vector2(500, 640)
	player.velocity = Vector2.ZERO
	player.facing = 1
	zombie.global_position = Vector2(575, 640)
	zombie.health = 30
	zombie.stagger_timer = 0.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.mana = 100.0
	player.melee_timer = 0.0
	# Mouse longe a direita para mirar o golpe para a direita.
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1100, 360)
	motion.global_position = Vector2(1100, 360)
	Input.parse_input_event(motion)
	await get_tree().physics_frame
	Input.action_press("attack")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("attack")
	check(zombie.health == 20, "clique (cano) causou 10 de dano (vida %d)" % zombie.health)
	check(player.mana >= 99.0, "cano nao gastou mana (%.1f)" % player.mana)

	# Matar o zumbi so no cano solta essencia.
	var essence_before: int = player.essence
	for hit in 2:
		await get_tree().create_timer(0.45).timeout
		zombie.global_position = player.global_position + Vector2(70, 0)
		zombie.stagger_timer = 0.0
		player.melee_timer = 0.0
		Input.action_press("attack")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("attack")
	check(zombie.dead, "zumbi morreu com golpes de cano")
	await get_tree().create_timer(2.5).timeout
	check(player.essence > essence_before,
		"essencia coletada apos morte no cano (%d -> %d)" % [essence_before, player.essence])

	# F atira magia gastando mana.
	player.mana = 100.0
	player.shoot_timer = 0.0
	Input.action_press("shoot")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("shoot")
	check(player.mana <= 90.5, "F atirou magia gastando mana (%.1f)" % player.mana)

	if failures.is_empty():
		print("TODOS OS TESTES PASSARAM")
	else:
		print("FALHAS: ", failures)
	get_tree().quit(0 if failures.is_empty() else 1)
