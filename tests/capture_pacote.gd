extends Node
## Vídeo de prova do pacote ChatGPT: idle/walk/run/combate (Xvfb, 60fps).
var capturing := false
var frame_no := 0

func _process(_delta: float) -> void:
	if capturing:
		get_viewport().get_texture().get_image().save_png(
			"/tmp/pacote-frames/%04d.png" % frame_no)
		frame_no += 1

func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	var player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)
	player.global_position = Vector2(300, 640)
	player.velocity = Vector2.ZERO
	capturing = true
	await get_tree().create_timer(2.0).timeout  # idle
	Input.action_press("walk")
	Input.action_press("move_right")
	await get_tree().create_timer(2.0).timeout  # walk
	Input.action_release("walk")
	await get_tree().create_timer(2.2).timeout  # run
	Input.action_release("move_right")
	await get_tree().create_timer(0.8).timeout  # idle
	for i in 3:  # combo soco/soco/chute
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		ev.position = Vector2(900, 360)
		Input.parse_input_event(ev)
		await get_tree().create_timer(0.55).timeout
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1100, 360)
	motion.global_position = Vector2(1100, 360)
	Input.parse_input_event(motion)
	player.unlock_pistol()
	player.aim_override = Vector2(1, -0.15)
	await get_tree().create_timer(0.4).timeout
	Input.action_press("attack")
	await get_tree().create_timer(0.1).timeout
	Input.action_release("attack")
	await get_tree().create_timer(1.2).timeout  # tiro de pistola + tracer
	capturing = false
	print("CAPTURA PACOTE OK quadros=", frame_no)
	get_tree().quit(0)
