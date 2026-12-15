extends Node
## Vídeo de prova da correção de direção (15/12/2026): mira
## cruzando o eixo da Luna rápido várias vezes sem girar em loop,
## andando e atirando nos dois sentidos. Tela inteira 1280x720
## a 60fps via Movie Maker.

var player: Node2D
var main: Node2D


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func aim_at(offset_x: float, offset_y := -118.0) -> void:
	player.aim_point_override = player.global_position \
		+ Vector2(offset_x, offset_y)


func click() -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(1000, 300)
	Input.parse_input_event(ev)
	await wait(0.06)
	ev = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = false
	ev.position = Vector2(1000, 300)
	Input.parse_input_event(ev)


func wiggle(seconds: float, amplitude: float) -> void:
	# Mouse cruzando o eixo rápido, como no bug reportado.
	var t := 0.0
	var side := 1.0
	while t < seconds:
		aim_at(side * amplitude)
		side = -side
		await wait(0.05)
		t += 0.05


func _ready() -> void:
	Engine.max_fps = 60
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(0.4)
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)
		z.health = 10000
		z.global_position = Vector2(3250, 640)
	player.global_position = Vector2(700, 640)
	player.velocity = Vector2.ZERO
	await wait(0.3)
	player.unlock_weapon(1)
	player.equip_weapon(1)
	aim_at(300.0)
	await wait(0.4)

	# 1) Mira cruzando o eixo rápido dentro da zona morta: parada.
	await wiggle(1.4, 40.0)
	aim_at(300.0)
	await wait(0.3)

	# 2) Cruzamentos claros alternados: vira uma vez por cruzamento.
	for i in 2:
		aim_at(-300.0)
		await wait(0.4)
		aim_at(300.0)
		await wait(0.4)

	# 3) Atirar para a direita, virar e atirar para a esquerda.
	aim_at(320.0)
	await wait(0.3)
	await click()
	await wait(0.4)
	aim_at(-320.0)
	await wait(0.35)
	await click()
	await wait(0.4)

	# 4) Andando para a direita com a mira cruzando o eixo.
	Input.action_press("move_right")
	await wiggle(1.2, 40.0)
	Input.action_release("move_right")
	await wait(0.3)

	# 5) Andando para a esquerda atirando para a esquerda.
	aim_at(-320.0)
	await wait(0.4)
	Input.action_press("move_left")
	await wait(0.4)
	await click()
	await wait(0.4)
	Input.action_release("move_left")
	aim_at(300.0)
	await wait(0.4)
	get_tree().quit()
