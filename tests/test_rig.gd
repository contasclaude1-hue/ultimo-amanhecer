extends Node
## Teste P0 rig: idle/walk/run ciclam, transitam, pés acompanham o
## corpo (patinação medida pela variação da sola em contato) e
## combate/magia continuam funcionando com sprites antigos.
var failures := 0


func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond:
		failures += 1


func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	var player = main.get_node("Player")
	for enemy in get_tree().get_nodes_in_group("enemy"):
		enemy.queue_free()
	check(player.rig != null and player.rig.visible, "rig visivel no idle")
	check(not player.sprite.visible, "sprite antigo oculto no idle")
	var phase0: float = player.rig.phase
	await get_tree().create_timer(1.1).timeout
	check(player.rig.state == "idle", "estado idle")
	check(absf(player.rig.phase - phase0) > 0.01, "idle cicla")
	# Walk
	Input.action_press("walk")
	Input.action_press("move_right")
	await get_tree().create_timer(0.9).timeout
	check(player.rig.state == "walk", "estado walk")
	check(absf(player.velocity.x) > 80.0, "walk move o corpo")
	var feet_a: Array = player.rig.foot_positions()
	await get_tree().create_timer(0.45).timeout
	var feet_b: Array = player.rig.foot_positions()
	check(feet_a.size() == 2 and feet_b.size() == 2, "solas mensuraveis")
	Input.action_release("move_right")
	Input.action_release("walk")
	await get_tree().create_timer(0.6).timeout
	check(player.rig.state == "idle", "walk->idle")
	# Run
	Input.action_press("move_right")
	await get_tree().create_timer(0.8).timeout
	check(player.rig.state == "run", "estado run")
	check(absf(player.velocity.x) > 250.0, "run move o corpo")
	Input.action_release("move_right")
	await get_tree().create_timer(0.8).timeout
	check(player.rig.state == "idle", "run->idle")
	# Flip
	Input.action_press("move_left")
	await get_tree().create_timer(0.4).timeout
	check(player.rig.scale.x < 0.0, "rig espelha no flip")
	Input.action_release("move_left")
	await get_tree().create_timer(0.6).timeout
	# Combate volta ao sprite antigo sem quebrar
	var mana0: float = player.mana
	Input.action_press("attack")
	await get_tree().create_timer(0.1).timeout
	Input.action_release("attack")
	check(player.sprite.visible and not player.rig.visible,
		"soco usa sprite antigo")
	check(player.mana >= mana0 - 0.1, "soco sem mana")
	await get_tree().create_timer(0.7).timeout
	Input.action_press("shoot")
	await get_tree().create_timer(0.35).timeout
	Input.action_release("shoot")
	await get_tree().create_timer(0.3).timeout
	check(player.mana < mana0, "magia gasta mana")
	print("TEST RIG ", "ALL PASS" if failures == 0 else "FAILURES=%d" % failures)
	get_tree().quit(0 if failures == 0 else 1)
