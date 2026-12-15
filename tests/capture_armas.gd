extends Node
## Vídeo de prova do sistema de armas (Xvfb, 60fps): combo
## soco/soco/chute desarmada, correr até o baú de pistola e abrir,
## atirar no zumbi (tracer/flash/cápsula), coletar drop de munição,
## recarregar, abrir baú de munição e atirar de novo.

var capturing := false
var frame_no := 0


func _process(_delta: float) -> void:
	if capturing:
		get_viewport().get_texture().get_image().save_png(
			"/tmp/armas-frames/%04d.png" % frame_no)
		frame_no += 1


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func click() -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(1000, 300)
	Input.parse_input_event(ev)
	await wait(0.05)
	ev = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = false
	ev.position = Vector2(1000, 300)
	Input.parse_input_event(ev)


func _ready() -> void:
	Engine.max_fps = 60
	DirAccess.make_dir_recursive_absolute("/tmp/armas-frames")
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(0.4)
	var player = main.get_node("Player")
	var zombies = get_tree().get_nodes_in_group("enemy")
	for z in zombies:
		z.set_physics_process(false)
	zombies[0].drop_roll_override = 0.1  # garante drop de munição
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1000, 300)
	motion.global_position = Vector2(1000, 300)
	Input.parse_input_event(motion)
	player.global_position = Vector2(430, 640)
	player.velocity = Vector2.ZERO
	zombies[0].global_position = Vector2(950, 640)
	capturing = true
	await wait(0.8)  # idle desarmada, HUD "Desarmada"
	# Combo soco/soco/chute no ar (desarmada).
	for i in 3:
		await click()
		await wait(0.55)
	await wait(0.4)
	# Correr até o baú de pistola (x=820).
	Input.action_press("move_right")
	await wait(1.05)
	Input.action_release("move_right")
	await wait(0.45)
	Input.action_press("interact")
	await wait(0.1)
	Input.action_release("interact")
	await wait(1.5)  # interact + "Pistola desbloqueada!"
	# Mirar e atirar 2x no zumbi (morre, dropa munição).
	player.aim_override = Vector2(1, -0.22)
	await wait(0.5)
	await click()
	await wait(0.55)
	await click()
	await wait(0.9)
	# Andar até coletar a caixa de munição do drop.
	Input.action_press("move_right")
	await wait(0.75)
	Input.action_release("move_right")
	await wait(0.5)
	# Dois tiros no chão (impacto poeira) e recarregar.
	player.aim_override = Vector2(1, 0.55)
	await click()
	await wait(0.5)
	await click()
	await wait(0.6)
	player.aim_override = Vector2(1, -0.1)
	Input.action_press("reload")
	await wait(0.1)
	Input.action_release("reload")
	await wait(1.9)  # recarga 1,2s + HUD cheio
	# Corte para o baú de munição (x=1700) e abrir.
	player.global_position = Vector2(1600, 640)
	player.velocity = Vector2.ZERO
	zombies[1].global_position = Vector2(1950, 640)
	await wait(0.5)
	Input.action_press("move_right")
	await wait(0.32)
	Input.action_release("move_right")
	await wait(0.4)
	Input.action_press("interact")
	await wait(0.1)
	Input.action_release("interact")
	await wait(1.5)  # "+24 munição"
	# Guardar (1) e equipar (2), tiro final no zumbi.
	Input.action_press("weapon_1")
	await wait(0.1)
	Input.action_release("weapon_1")
	await wait(0.55)
	Input.action_press("weapon_2")
	await wait(0.1)
	Input.action_release("weapon_2")
	player.aim_override = Vector2(1, -0.2)
	await wait(0.5)
	await click()
	await wait(1.0)
	capturing = false
	print("CAPTURA ARMAS OK quadros=", frame_no)
	get_tree().quit(0)
