extends Node
## Vídeo curto da pistola corrigida (Xvfb, 60fps): abrir o baú e
## equipar, andar/correr com a arma na mão, mirar e atirar no zumbi,
## recarregar e atirar para a esquerda.

var capturing := false
var frame_no := 0


func _process(_delta: float) -> void:
	if capturing:
		get_viewport().get_texture().get_image().save_png(
			"/tmp/arma-corrigida-frames/%04d.png" % frame_no)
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
	DirAccess.make_dir_recursive_absolute("/tmp/arma-corrigida-frames")
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(0.4)
	var player = main.get_node("Player")
	var zombies = get_tree().get_nodes_in_group("enemy")
	for z in zombies:
		z.set_physics_process(false)
	zombies[0].global_position = Vector2(980, 640)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1000, 300)
	motion.global_position = Vector2(1000, 300)
	Input.parse_input_event(motion)
	player.global_position = Vector2(760, 640)
	player.velocity = Vector2.ZERO
	capturing = not OS.get_cmdline_user_args().has("--movie")
	await wait(0.6)  # idle desarmada
	# Correr até o baú de pistola (x=820) e abrir: equipa na mão.
	Input.action_press("move_right")
	await wait(0.25)
	Input.action_release("move_right")
	await wait(0.35)
	Input.action_press("interact")
	await wait(0.1)
	Input.action_release("interact")
	await wait(1.3)  # "Pistola desbloqueada!" + idle equipada
	# Andar e correr com a arma abaixada na mão.
	Input.action_press("walk")
	Input.action_press("move_left")
	await wait(0.9)
	Input.action_release("walk")
	await wait(0.7)  # run equipada
	Input.action_release("move_left")
	await wait(0.45)
	# Mirar no zumbi e atirar 2x (morre).
	player.aim_override = Vector2(1, -0.06)
	player._aim_hold_timer = 0.8
	await wait(0.55)
	await click()
	await wait(0.6)
	await click()
	await wait(0.8)
	# Recarregar (arma abaixada nas mãos) e tiro para a esquerda.
	Input.action_press("reload")
	await wait(0.1)
	Input.action_release("reload")
	await wait(1.7)
	player.aim_override = Vector2(-1, -0.25)
	player._aim_hold_timer = 0.8
	await wait(0.55)
	await click()
	await wait(0.9)
	capturing = false
	print("CAPTURA ARMA CORRIGIDA OK quadros=", frame_no)
	get_tree().quit(0)
