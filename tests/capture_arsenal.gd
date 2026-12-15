extends Node
## Vídeo de prova do arsenal (Xvfb, 60fps): correr até o baú da
## pistola, abrir (pickup), mirar/atirar no zumbi, recarregar,
## trocar p/ espingarda (baú) e atirar, HUD/itens novos.

var capturing := false
var frame_no := 0


func _process(_delta: float) -> void:
	if capturing:
		get_viewport().get_texture().get_image().save_png(
			"/tmp/arsenal-frames/%04d.png" % frame_no)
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


func tap(action: String) -> void:
	Input.action_press(action)
	await wait(0.1)
	Input.action_release(action)


func _ready() -> void:
	Engine.max_fps = 60
	DirAccess.make_dir_recursive_absolute("/tmp/arsenal-frames")
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(0.4)
	var player = main.get_node("Player")
	var zombies = get_tree().get_nodes_in_group("enemy")
	for z in zombies:
		z.set_physics_process(false)
	zombies[0].drop_roll_override = 0.1
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1000, 300)
	motion.global_position = Vector2(1000, 300)
	Input.parse_input_event(motion)
	player.global_position = Vector2(600, 640)
	player.velocity = Vector2.ZERO
	zombies[0].global_position = Vector2(980, 640)
	capturing = true
	await wait(0.7)  # idle desarmada, placa interagir, HUD
	# Correr até o baú da pistola (x=820) e abrir: pickup.
	Input.action_press("move_right")
	await wait(0.55)
	Input.action_release("move_right")
	await wait(0.4)
	await tap("interact")
	await wait(1.8)  # interact + pickup + "Pistola desbloqueada!"
	# Mirar e atirar 2x no zumbi (morre, dropa munição).
	player.aim_override = Vector2(1, -0.2)
	await wait(0.6)
	await click()
	await wait(0.6)
	await click()
	await wait(1.0)
	# Recarregar (animação armada do pacote).
	await tap("reload")
	await wait(1.7)
	# Corte p/ o baú da espingarda (x=1550): abrir e atirar.
	player.global_position = Vector2(1500, 640)
	player.velocity = Vector2.ZERO
	zombies[1].global_position = Vector2(1850, 640)
	await wait(0.5)
	Input.action_press("move_right")
	await wait(0.12)
	Input.action_release("move_right")
	await wait(0.35)
	await tap("interact")
	await wait(1.8)  # "Espingarda desbloqueada!" + HUD novo
	player.aim_override = Vector2(1, -0.15)
	await wait(0.5)
	await click()  # 6 projéteis + clarão + cartucho
	await wait(1.1)
	# Trocar de volta p/ pistola (tecla 2) e guardar (tecla 1).
	await tap("weapon_2")
	await wait(0.8)
	await tap("weapon_1")
	await wait(0.8)
	capturing = false
	print("CAPTURA ARSENAL OK quadros=", frame_no)
	get_tree().quit(0)
