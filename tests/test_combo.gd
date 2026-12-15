extends Node
## Combo soco->soco->chute sem mana, zumbi morre e solta essência, F gasta mana.
var failures: Array[String] = []
func check(cond: bool, label: String) -> void:
	if cond: print("PASS: ", label)
	else:
		failures.append(label); print("FAIL: ", label)
func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var player = main.get_node("Player")
	var sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
	check(sprite.sprite_frames.get_frame_count("punch") == 12, "soco tem 12 quadros")
	check(sprite.sprite_frames.get_frame_count("kick") == 12, "chute tem 12 quadros")
	var zombies = get_tree().get_nodes_in_group("enemy")
	check(zombies.size() >= 1, "ha zumbis na fase (%d)" % zombies.size())
	var z = zombies[0]
	z.speed_factor = 0.0
	player.global_position = Vector2(500, 640)
	player.velocity = Vector2.ZERO
	player.facing = 1
	sprite.flip_h = false
	z.global_position = Vector2(575, 640)
	z.health = 30
	z.stagger_timer = 0.0
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1100, 360)
	motion.global_position = Vector2(1100, 360)
	Input.parse_input_event(motion)
	for i in 15: await get_tree().physics_frame
	Input.parse_input_event(motion)
	for i in 5: await get_tree().physics_frame
	player.global_position = Vector2(500, 640)
	player.velocity = Vector2.ZERO
	z.global_position = Vector2(575, 640)
	var hp0: int = z.health
	var mana0: float = player.mana
	var ess0: int = player.essence
	# Combo: 3 cliques encadeados (buffer durante o golpe).
	for golpe in 3:
		Input.action_press("attack")
		await get_tree().physics_frame
		Input.action_release("attack")
		for i in 34: await get_tree().physics_frame
		if is_instance_valid(z) and not z.dead:
			z.global_position = player.global_position + Vector2(75, 0)
			z.stagger_timer = 0.0
	for i in 40: await get_tree().physics_frame
	check(absf(player.mana - mana0) < 1.0 or player.mana >= mana0 - 0.01,
		"combo nao gastou mana (%.1f -> %.1f)" % [mana0, player.mana])
	check(not is_instance_valid(z) or z.dead or z.health < hp0,
		"combo causou dano/morte no zumbi")
	for i in 90: await get_tree().physics_frame
	check(player.essence > ess0, "essencia coletada apos combo (%d -> %d)" % [ess0, player.essence])
	# F = magia gasta mana.
	player.mana = 100.0
	Input.action_press("shoot")
	await get_tree().physics_frame
	Input.action_release("shoot")
	for i in 15: await get_tree().physics_frame
	Input.parse_input_event(motion)
	for i in 5: await get_tree().physics_frame
	check(player.mana < 95.0, "F atirou magia gastando mana (%.1f)" % player.mana)
	print("RESULT: ", "ALL PASS" if failures.is_empty() else "FAILURES %s" % str(failures))
	get_tree().quit(0 if failures.is_empty() else 1)
