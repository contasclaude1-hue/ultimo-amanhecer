extends Node
## Combo soco->soco->chute (desarmada), zumbi morre e solta essência, F = soco (sem magia/mana).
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
	check(sprite.sprite_frames.get_frame_count("punch") == 6, "soco tem 6 poses")
	check(sprite.sprite_frames.get_frame_count("kick") == 6, "chute tem 6 poses")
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
	check(player.get("mana") == null and not player.has_pistol,
		"sem mana e desarmada no combo")
	check(not is_instance_valid(z) or z.dead or z.health < hp0,
		"combo causou dano/morte no zumbi")
	for i in 90: await get_tree().physics_frame
	check(player.essence > ess0, "essencia coletada apos combo (%d -> %d)" % [ess0, player.essence])
	# F = soco (magia removida), sem projetil de magia.
	var z2 = zombies[1]
	z2.set_physics_process(false)
	z2.health = 100
	z2.dead = false
	player.global_position = Vector2(500, 640)
	player.velocity = Vector2.ZERO
	z2.global_position = Vector2(575, 640)
	await get_tree().physics_frame
	Input.action_press("melee_f")
	await get_tree().physics_frame
	Input.action_release("melee_f")
	for i in 35: await get_tree().physics_frame
	check(z2.health < 100, "F socou (100 -> %d)" % z2.health)
	check(get_tree().get_nodes_in_group("bullet").is_empty(),
		"F nao criou projetil")
	print("RESULT: ", "ALL PASS" if failures.is_empty() else "FAILURES %s" % str(failures))
	get_tree().quit(0 if failures.is_empty() else 1)
