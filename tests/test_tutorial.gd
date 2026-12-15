extends Node
## Rework fases + tutorial (15/12/2026): tutorial guiado passo a
## passo completável (19 lições, ação avança, saída vence, pular
## existe), Fases 1/2 reorganizadas (sem placas desenhadas, baús
## sobre superfícies, placas só perto, zumbis 9/12) e menu novo
## (Jogar=tutorial, Selecionar fase, Pular tutorial, versão).

var failures: Array[String] = []
var main: Node2D
var player: Node2D


func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failures.append(label)
		print("FAIL: ", label)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func goto(x: float, y: float = 620.0) -> void:
	player.global_position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	await frames(8)


func tap(action: String) -> void:
	Input.action_press(action)
	await frames(4)
	Input.action_release(action)
	await frames(4)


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
	await wait(0.1)


func step_is(n: int, label: String) -> void:
	check(main.tutorial_step == n,
		"passo %d: %s (atual %d)" % [n, label, main.tutorial_step])


func load_phase(n: int) -> void:
	if is_instance_valid(main):
		main.queue_free()
		await frames(5)
	main = load("res://scenes/main.tscn").instantiate()
	main.phase = n
	main.start_with_menu = false
	add_child(main)
	await frames(6)
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)


func _ready() -> void:
	# ---------- menu novo ----------
	main = load("res://scenes/main.tscn").instantiate()
	main.set_meta("force_menu", true)
	add_child(main)
	await frames(6)
	var labels: Array[String] = []
	for layer in [main.menu_layer, main.select_layer]:
		for node in layer.get_children():
			for sub in node.get_children():
				if sub is Label:
					labels.append(sub.text)
	check("Pular tutorial" in labels and "Selecionar fase" in labels,
		"menu: Pular tutorial + Selecionar fase (%s)" % str(labels))
	check("Tutorial — Aprenda a jogar" in labels,
		"seleção inclui o tutorial")
	check(main.version_label.text == "Versão 0.3.0-campanha",
		"versão visível no menu: %s" % main.version_label.text)
	get_tree().paused = false
	main.queue_free()
	await frames(5)

	# ---------- tutorial passo a passo ----------
	await load_phase(0)
	check(main.phase_title.begins_with("Tutorial")
		and main.TUTORIAL_STEPS.size() == 19,
		"tutorial com 19 lições")
	check(main.zombies_remaining == 3, "3 zumbis de treino")
	check(main._tut_title.text == "Bem-vinda ao tutorial!",
		"painel mostra a 1ª lição")
	await goto(600)
	await frames(10)
	step_is(1, "objetivo -> andar/correr")
	Input.action_press("walk")
	Input.action_press("move_right")
	await wait(0.7)
	Input.action_release("walk")
	await wait(0.7)
	Input.action_release("move_right")
	await frames(6)
	step_is(2, "andar/correr -> pulo")
	await goto(980)  # fora da plataforma (não bate a cabeça)
	for i in 2:
		Input.action_press("jump")
		await wait(0.35)
		Input.action_release("jump")
		await wait(0.9)
	step_is(3, "pulo -> dash")
	await goto(1540)
	Input.action_press("move_right")
	await tap("dash")
	await wait(0.5)
	Input.action_release("move_right")
	step_is(4, "dash -> agachar")
	await goto(1920)
	Input.action_press("crouch")
	Input.action_press("move_right")
	await wait(1.2)
	Input.action_release("crouch")
	Input.action_release("move_right")
	step_is(5, "agachar -> escada")
	await goto(2324)
	Input.action_press("move_up")
	await wait(1.0)
	Input.action_release("move_up")
	step_is(6, "escada -> água")
	await goto(2570, 700)
	await frames(20)
	check(player.in_water, "entrou na água do tutorial")
	await goto(2720)
	await frames(10)
	step_is(7, "água -> combo")
	await goto(2980)
	for i in 3:
		await tap("attack")
		await wait(0.55)
	step_is(8, "combo -> bloqueio")
	await goto(3400)
	Input.action_press("block")
	await wait(1.3)
	Input.action_release("block")
	await frames(6)
	step_is(9, "bloqueio -> baú")
	await goto(3760)
	for attempt in 4:
		if main.chests[0].opened:
			break
		await press_event("interact")
		await wait(1.2)
	step_is(10, "baú essência -> arma")
	check(player.essence >= 5, "essência do baú coletada")
	await goto(4140)
	for attempt in 4:
		if main.chests[1].opened:
			break
		await press_event("interact")
		await wait(1.2)
	step_is(11, "arma -> atirar")
	check(player.current_weapon == 1, "pistola equipada no tutorial")
	await goto(4520)
	player.aim_override = Vector2(1, -0.1)
	player.fire_timer = 0.0
	await tap("attack")
	await wait(0.5)
	step_is(12, "atirar -> recarga")
	await tap("reload")
	await wait(0.4)
	step_is(13, "recarga -> trocar")
	await tap("weapon_1")
	await wait(0.3)
	await tap("weapon_2")
	await wait(0.4)
	step_is(14, "trocar -> munição")
	await goto(5600)
	for attempt in 4:
		if main.chests[2].opened:
			break
		await press_event("interact")
		await wait(1.2)
	step_is(15, "munição -> cura")
	await goto(6020, 594)
	await wait(0.6)
	step_is(16, "cura -> checkpoint")
	await goto(6300)
	await press_event("interact")
	await wait(0.4)
	step_is(17, "checkpoint -> loja")
	check(main.checkpoint_active, "checkpoint do tutorial ativo")
	await goto(6660)
	await press_event("interact")
	await wait(0.4)
	check(main.shop_open, "loja do tutorial abre")
	main.close_shop()
	await frames(10)
	step_is(18, "loja -> objetivo/vitória")
	await goto(7140)
	Input.action_press("move_right")
	await wait(1.0)
	Input.action_release("move_right")
	await frames(10)
	check(main.victory_shown and main.victory_layer.visible,
		"saída do tutorial vence")
	check(main.tutorial_step >= 19, "todas as lições concluídas")
	var next_label := ""
	for sub in main.victory_next_button.get_children():
		if sub is Label:
			next_label = sub.text
	check(next_label == "Começar a Fase 1",
		"vitória do tutorial leva à Fase 1")

	# ---------- fases reorganizadas/completáveis ----------
	for phase_no in [1, 2]:
		await load_phase(phase_no)
		var surfaces: Array = main.grounds + main.platforms
		var on_surface := true
		for chest in main.chests:
			var ok := false
			for rect in surfaces:
				if absf(chest.pos.y - rect.position.y) < 1.0 \
						and chest.pos.x >= rect.position.x \
						and chest.pos.x <= rect.position.x + rect.size.x:
					ok = true
			if not ok:
				on_surface = false
		check(on_surface, "Fase %d: baús sobre superfícies" % phase_no)
		check(main.sign_defs.is_empty(),
			"Fase %d: sem placas desenhadas poluindo" % phase_no)
		check(not main.chests[main.chests.size() - 1].plate.visible,
			"Fase %d: placa do baú oculta de longe" % phase_no)
		var expected := 9 if phase_no == 1 else 12
		check(main.zombies_remaining == expected,
			"Fase %d: %d zumbis" % [phase_no, expected])
		check(main.exit_x > 0.0 or phase_no == 1,
			"Fase %d: objetivo de vitória presente" % phase_no)

	if failures.is_empty():
		print("ALL PASS test_tutorial")
	else:
		print("FAILURES: ", failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)
