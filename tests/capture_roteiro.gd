extends Node
## ROTEIRO DE TESTES DO ARSENAL gravado em vídeo (pedido do Maycon
## 15/12/2026): tela inteira 1280x720 a 60fps, um take contínuo —
## desarmada soco/chute, baú da pistola, mira nas direções, atirar,
## recarregar, clique seco, as 7 armas desbloqueadas nos baús e
## atirando, baú de munição, drop de zumbi coletado, HUD/ícones,
## zumbis mortos. Zumbis com física pausada p/ o roteiro ser
## determinístico; nenhum gameplay alterado.

var capturing := false
var frame_no := 0
var player: Node2D
var zombies: Array = []


func _process(_delta: float) -> void:
	if capturing:
		get_viewport().get_texture().get_image().save_png(
			"/tmp/roteiro-frames/%04d.png" % frame_no)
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


func hold_attack(sec: float) -> void:
	Input.action_press("attack")
	await wait(sec)
	Input.action_release("attack")


func tap(action: String) -> void:
	Input.action_press(action)
	await wait(0.1)
	Input.action_release(action)


func goto(x: float) -> void:
	player.global_position = Vector2(x, 640)
	player.velocity = Vector2.ZERO
	await wait(0.45)


func open_chest(x: float) -> void:
	await goto(x - 25)
	await tap("interact")
	await wait(1.9)  # interact + pickup + mensagem


func target(z: Node2D, dx: float, hp: int) -> void:
	z.global_position = player.global_position + Vector2(dx, 0)
	z.health = hp
	z.dead = false


func _ready() -> void:
	Engine.max_fps = 60
	DirAccess.make_dir_recursive_absolute("/tmp/roteiro-frames")
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(0.4)
	player = main.get_node("Player")
	zombies = get_tree().get_nodes_in_group("enemy")
	for z in zombies:
		z.set_physics_process(false)
		z.health = 10000
		z.global_position = Vector2(3250, 640)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1000, 300)
	motion.global_position = Vector2(1000, 300)
	Input.parse_input_event(motion)
	player.global_position = Vector2(430, 640)
	player.velocity = Vector2.ZERO
	capturing = not OS.get_cmdline_user_args().has("--movie")

	# 1) Desarmada: combo soco/soco/chute no zumbi.
	target(zombies[0], 78, 500)
	await wait(0.8)
	for i in 3:
		await click()
		await wait(0.55)
		zombies[0].global_position = player.global_position + Vector2(78, 0)
	await wait(0.5)

	# 2) Correr até o baú da pistola e abrir (pickup).
	zombies[0].global_position = Vector2(3250, 640)
	Input.action_press("move_right")
	await wait(0.95)
	Input.action_release("move_right")
	await wait(0.4)
	await tap("interact")
	await wait(1.9)

	# 3) Mira nas direções (poses aim_*) atirando.
	for dir in [Vector2(1, -0.9), Vector2(1, -0.35), Vector2(1, 0),
			Vector2(1, 0.4), Vector2(1, 0.95)]:
		player.aim_override = dir
		player.fire_timer = 0.0
		await wait(0.45)
		await click()
		await wait(0.45)

	# 4) Matar o zumbi comum com 2 tiros (dropa munição).
	target(zombies[0], 240, 30)
	zombies[0].drop_roll_override = 0.1
	player.aim_override = Vector2(1, -0.2)
	await wait(0.5)
	await click()
	await wait(0.6)
	await click()
	await wait(1.2)
	# Coletar a caixa de munição do drop.
	Input.action_press("move_right")
	await wait(0.75)
	Input.action_release("move_right")
	await wait(0.5)

	# 5) Recarregar; clique seco (pente forçado p/ a gravação); recarregar.
	await tap("reload")
	await wait(1.7)
	player.mags[1] = 1
	await click()
	await wait(0.5)
	await click()  # clique seco + dry_fire
	await wait(0.8)
	await tap("reload")
	await wait(1.7)

	# 6) Submetralhadora (baú x1120): rajada automática.
	await open_chest(1120)
	target(zombies[1], 280, 500)
	player.aim_override = Vector2(1, -0.18)
	await wait(0.4)
	await hold_attack(0.9)
	await wait(0.5)

	# 7) Espingarda (baú x1550): 6 projéteis + cartucho.
	await open_chest(1550)
	target(zombies[2], 230, 500)
	player.aim_override = Vector2(1, -0.15)
	await wait(0.4)
	await click()
	await wait(1.1)

	# 8) Baú de munição (x1700): munição da arma atual.
	await open_chest(1700)
	await wait(0.3)

	# 9) Rifle de assalto (baú x2050): rajada.
	await open_chest(2050)
	target(zombies[3], 300, 500)
	player.aim_override = Vector2(1, -0.18)
	await wait(0.4)
	await hold_attack(0.9)
	await wait(0.5)

	# 10) Rifle de precisão (baú x2320): tiro forte.
	await open_chest(2320)
	target(zombies[4], 320, 500)
	player.aim_override = Vector2(1, -0.16)
	await wait(0.4)
	await click()
	await wait(1.3)

	# 11) Besta (baú x2820): virote visível, sem clarão/cápsula.
	await open_chest(2820)
	target(zombies[5], 300, 500)
	player.aim_override = Vector2(1, -0.14)
	await wait(0.4)
	await click()
	await wait(1.2)
	await tap("reload")
	await wait(1.8)

	# 12) Arma improvisada (baú x3050): dispersão alta.
	await open_chest(3050)
	target(zombies[6], 260, 500)
	player.aim_override = Vector2(1, -0.18)
	await wait(0.4)
	await click()
	await wait(0.7)
	await click()
	await wait(0.9)

	# 13) Trocar pelas teclas 1-8 (draw/holster + HUD de cada arma).
	player.aim_override = Vector2.ZERO
	for n in range(1, 9):
		await tap("weapon_%d" % n)
		await wait(0.55)
	await tap("weapon_1")
	await wait(0.8)

	capturing = false
	print("ROTEIRO ARSENAL OK quadros=", frame_no)
	get_tree().quit(0)
