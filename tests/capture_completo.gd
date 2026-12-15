extends Node
## VÍDEO COMPLETO (15/12/2026): tela inteira 1280x720 60fps, um take
## — menu -> seleção de fase -> Fase 2 Hospital (andar/correr/pular/
## dash/agachar, escada, água) -> combo desarmado -> baús e as 7
## armas atirando/recarregando/trocando (1-8) -> 9 tipos de zumbi ->
## checkpoint, loja, drops/cura -> pausa -> morte/respawn no
## checkpoint -> vitória na saída. Zumbis com física pausada e HP
## alto p/ o roteiro ser determinístico (nomes forçados visíveis);
## nenhum gameplay alterado.

var main: Node2D
var player: Node2D
var by_type := {}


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


func hold(action: String, sec: float) -> void:
	Input.action_press(action)
	await wait(sec)
	Input.action_release(action)


func goto(x: float, y: float = 640.0) -> void:
	player.global_position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	await wait(0.55)


func open_chest(x: float, y: float = 640.0) -> void:
	await goto(x - 25, y)
	await tap("interact")
	await wait(1.9)


func target(type: String, dx: float, hp: int = 500) -> Node2D:
	var z: Node2D = by_type[type]
	z.global_position = player.global_position + Vector2(dx, 0)
	z.health = hp
	z.dead = false
	z.aggro = true  # stem de combate/perseguição da música dinâmica
	z.name_label.visible = true
	return z


func shoot_reload(auto_sec: float = 0.0) -> void:
	player.aim_override = Vector2(1, -0.16)
	player.fire_timer = 0.0
	await wait(0.45)
	if auto_sec > 0.0:
		await hold("attack", auto_sec)
	else:
		await click()
	await wait(0.7)
	await tap("reload")
	await wait(2.6)  # recarga mais longa: 2,4s (precisão)


func _ready() -> void:
	Engine.max_fps = 60
	main = load("res://scenes/main.tscn").instantiate()
	main.set_meta("force_menu", true)
	add_child(main)
	await wait(0.5)
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1000, 300)
	motion.global_position = Vector2(1000, 300)
	Input.parse_input_event(motion)

	# 1) Menu principal -> seleção -> Fase 2 Hospital.
	await wait(1.8)
	main.show_phase_select()
	await wait(1.8)
	main.choose_phase(2)
	await wait(0.8)
	for child in get_children():
		if child.get("phase") == 2:
			main = child
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)
		z.health = 10000
		z.global_position = Vector2(4550, 640)
		if not by_type.has(z.zombie_type):
			by_type[z.zombie_type] = z
	await wait(2.2)  # título da fase

	# 2) Movimento: andar (Ctrl), correr, pular, dash, agachar.
	Input.action_press("walk")
	await hold("move_right", 1.1)
	Input.action_release("walk")
	await hold("move_right", 0.9)
	Input.action_press("move_right")
	await tap("jump")
	await wait(0.8)
	Input.action_release("move_right")
	await wait(0.4)
	Input.action_press("move_right")
	await tap("dash")
	await wait(0.7)
	Input.action_release("move_right")
	Input.action_press("crouch")
	await hold("move_right", 1.0)
	Input.action_release("crouch")
	await wait(0.4)

	# 3) Escada curta (recepção): sobe e desce.
	await goto(509)
	Input.action_press("move_up")
	await wait(0.9)
	Input.action_release("move_up")
	await wait(0.6)
	Input.action_press("move_down")
	await wait(0.9)
	Input.action_release("move_down")
	await wait(0.4)

	# 4) Combo desarmado soco/soco/chute no zumbi comum.
	await goto(300)
	var comum := target("comum", 78)
	await wait(0.7)
	for i in 3:
		await click()
		await wait(0.55)
		comum.global_position = player.global_position + Vector2(78, 0)
	await wait(0.5)
	comum.global_position = Vector2(4550, 640)
	comum.name_label.visible = false

	# 5) Baú da pistola, matar o comum (drop), coletar, recarregar.
	await open_chest(450)
	target("comum", 240, 30).drop_roll_override = 0.1
	player.aim_override = Vector2(1, -0.18)
	await wait(0.5)
	await click()
	await wait(0.6)
	await click()
	await wait(1.4)
	await hold("move_right", 0.8)  # coleta caixa + essência
	await wait(0.5)
	await tap("reload")
	await wait(1.6)

	# 6) Submetralhadora: rajada na enfermeira + recarga.
	await open_chest(1150)
	target("comum_enfermeira", 280)
	await shoot_reload(0.9)

	# 7) Água da ala inundada: entra, nada e sai pulando.
	await goto(1520, 640)
	await wait(0.9)
	await hold("move_right", 0.7)
	Input.action_press("move_up")
	await wait(0.9)
	Input.action_release("move_up")
	await tap("jump")
	await wait(0.9)

	# 8) Checkpoint ativa (salva respawn).
	await goto(1620)
	await press_event("interact")
	await wait(1.5)

	# 9) Espingarda no rastejante + recarga; baú de munição.
	await open_chest(1850)
	target("rastejante", 230)
	await shoot_reload()
	await open_chest(2100)

	# 10) Rifle de assalto no corredor + recarga.
	await open_chest(2350)
	target("corredor", 300)
	await shoot_reload(0.9)

	# 11) Escada longa até a quarentena: baú de essência no topo.
	await goto(2474)
	Input.action_press("move_up")
	await wait(2.3)
	Input.action_release("move_up")
	await wait(0.5)
	await open_chest(2520, 280)
	await goto(2474, 280)
	Input.action_press("move_down")
	await wait(2.2)
	Input.action_release("move_down")
	await wait(0.4)

	# 12) Rifle de precisão no cuspidor + recarga.
	await open_chest(2750)
	target("cuspidor", 320)
	await shoot_reload()

	# 13) Explosivo morre e explode (tiro de precisão de novo).
	target("explosivo", 300, 40)
	player.aim_override = Vector2(1, -0.16)
	player.fire_timer = 0.0
	await wait(0.45)
	await click()
	await wait(1.8)

	# 14) Loja do laboratório portátil (em breve) e volta.
	await goto(3370)
	await press_event("interact")
	await wait(2.0)
	await press_event("ui_cancel")
	await wait(0.7)

	# 15) Besta no blindado + recarga.
	await open_chest(3650)
	target("blindado", 300)
	await shoot_reload()

	# 16) Improvisada no tanque + recarga; baú de munição final.
	await open_chest(4050)
	target("tanque", 260)
	await shoot_reload()
	await open_chest(4180)

	# 17) Mutante: últimos tiros; cura por bandagem (drop).
	target("mutante_especial", 280)
	player.aim_override = Vector2(1, -0.16)
	await wait(0.45)
	await click()
	await wait(0.8)
	await click()
	await wait(1.0)
	player.health = 55
	var heal := Node2D.new()
	heal.set_script(load("res://scripts/heal_drop.gd"))
	heal.amount = 25
	heal.global_position = player.global_position + Vector2(60, -46)
	main.add_child(heal)
	await hold("move_right", 0.6)
	await wait(0.8)

	# 18) Trocar pelas teclas 1-8 (HUD de cada arma).
	player.aim_override = Vector2.ZERO
	for n in range(1, 9):
		await tap("weapon_%d" % n)
		await wait(0.6)
	await tap("weapon_2")
	await wait(0.7)

	# 19) Pausa e continua.
	await press_event("ui_cancel")
	await wait(1.8)
	await press_event("ui_cancel")
	await wait(0.7)

	# 20) Morte -> tela de morte -> renasce no checkpoint.
	player.invincible_timer = 0.0
	player.health = 5
	player.take_damage(50, player.global_position + Vector2(60, 0))
	await wait(3.8)
	await hold("move_right", 0.8)
	await wait(0.5)

	# 21) Vitória na saída do hospital.
	await goto(4420)
	await hold("move_right", 0.9)
	await wait(3.2)
	print("ROTEIRO COMPLETO OK")
	get_tree().quit(0)
