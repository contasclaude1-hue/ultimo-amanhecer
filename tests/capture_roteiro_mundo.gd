extends Node
## ROTEIRO DE TESTES DO PACOTE MUNDO gravado em vídeo (pedido do
## Maycon 15/12/2026): tela inteira 1280x720 a 60fps, um take —
## menu principal -> carregando -> Fase 1 Cidade destruída (correr,
## pular plataforma, escada, baú da pistola, atirar no zumbi,
## checkpoint, nadar armada, loja "em breve", pausa, agachar/defender
## armados, vitória, morte e renascimento no checkpoint).
## Zumbis com física pausada p/ o roteiro ser determinístico.

var player: Node2D
var main: Node2D
var zombies: Array = []


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func tap(action: String) -> void:
	Input.action_press(action)
	await wait(0.1)
	Input.action_release(action)


func press_event(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait(0.15)
	ev = InputEventAction.new()
	ev.action = action
	ev.pressed = false
	Input.parse_input_event(ev)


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


func run(sec: float, action: String = "move_right") -> void:
	Input.action_press(action)
	await wait(sec)
	Input.action_release(action)


func goto(x: float, y: float = 640.0) -> void:
	player.global_position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	await wait(0.55)


func _ready() -> void:
	Engine.max_fps = 60
	main = load("res://scenes/main.tscn").instantiate()
	main.set_meta("force_menu", true)
	add_child(main)
	await wait(0.4)
	player = main.get_node("Player")
	zombies = get_tree().get_nodes_in_group("enemy")
	for z in zombies:
		z.set_physics_process(false)
		z.health = 10000
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1000, 300)
	motion.global_position = Vector2(1000, 300)
	Input.parse_input_event(motion)

	# 1) Menu principal -> Jogar -> carregando -> fase.
	await wait(1.8)
	main.start_game()
	await wait(1.6)

	# 2) Correr pelo cenário novo e pular na plataforma.
	await run(0.85)
	Input.action_press("move_right")
	await tap("jump")
	await wait(0.75)
	Input.action_release("move_right")
	await wait(0.6)

	# 3) Escada: sobe até a plataforma e desce.
	await goto(600)
	Input.action_press("move_up")
	await wait(1.15)
	Input.action_release("move_up")
	await wait(0.7)
	Input.action_press("move_down")
	await wait(1.0)
	Input.action_release("move_down")
	await wait(0.5)

	# 4) Baú da pistola (interact + pickup armados).
	await run(0.65)
	await goto(795)
	await tap("interact")
	await wait(2.0)

	# 5) Atirar no zumbi comum (2 tiros, drop).
	zombies[0].global_position = player.global_position + Vector2(250, 0)
	zombies[0].health = 30
	zombies[0].drop_roll_override = 0.1
	player.aim_override = Vector2(1, -0.18)
	await wait(0.5)
	await click()
	await wait(0.7)
	await click()
	await wait(1.4)
	player.aim_override = Vector2.ZERO

	# 6) Checkpoint: ativa com E (salva o respawn).
	await goto(1215)
	await press_event("interact")
	await wait(1.4)

	# 7) Água: entra, nada armada e sai pulando.
	await goto(1360, 640)
	await wait(0.9)
	Input.action_press("move_right")
	await wait(0.8)
	Input.action_release("move_right")
	Input.action_press("move_up")
	await wait(0.9)
	Input.action_release("move_up")
	await tap("jump")
	await wait(0.9)

	# 8) Loja do laboratório portátil (em breve) e volta.
	await goto(1820)
	await press_event("interact")
	await wait(2.0)
	await press_event("ui_cancel")
	await wait(0.7)

	# 9) Agachar andando e defender, armada (complementos).
	Input.action_press("crouch")
	await run(1.1)
	Input.action_release("crouch")
	await wait(0.3)
	Input.action_press("block")
	await wait(1.0)
	Input.action_release("block")
	await wait(0.5)

	# 10) Pausa e continua.
	await press_event("ui_cancel")
	await wait(1.6)
	await press_event("ui_cancel")
	await wait(0.7)

	# 11) Vitória (pose armada + tela do pacote).
	player.play_victory()
	await wait(2.8)

	# 12) Morte -> tela de morte -> renasce no checkpoint.
	player.invincible_timer = 0.0
	player.health = 5
	player.take_damage(50, player.global_position + Vector2(60, 0))
	await wait(3.6)
	await run(0.7)
	await wait(0.6)
	print("ROTEIRO MUNDO OK")
	get_tree().quit(0)
