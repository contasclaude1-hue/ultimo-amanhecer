extends Node
## Fase 2 — Hospital abandonado (15/12/2026): carrega pelo layout
## do pacote, baús alcançáveis (sobre chão/plataforma, subidas da
## rota alta dentro do pulo ~162px ou com escada), 12 zumbis com os
## 9 tipos, checkpoint/loja, escadas/água, saída vence, seleção de
## fase troca Fase 1 -> Fase 2 e HUD organizado (grade/margens).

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


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.phase = 2
	main.start_with_menu = false
	add_child(main)
	await frames(5)
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)
	check(main.phase == 2
		and main.phase_title == "Fase 2 — Hospital abandonado",
		"Fase 2 Hospital carregada")
	check(player.global_position.distance_to(Vector2(100, 620)) < 40.0,
		"spawn da recepção (%s)" % player.global_position)
	var parallax := 0
	for node in main.get_children():
		if node is ParallaxBackground:
			parallax = node.get_child_count()
	check(parallax == 5, "parallax 5 camadas do hospital")
	check(main.ladder_rects.size() == 3 and main.water_rects.size() == 1,
		"3 escadas (2 do layout + fosso seco) e 1 água (ala inundada)")
	check(main.checkpoint_pos == Vector2(1650, 640)
		and main.shop_pos == Vector2(3400, 640),
		"checkpoint x1650 e loja x3400")
	# Baús: 7 armas + 2 munição + 2 essência, todos sobre superfície.
	var kinds := {"weapon": 0, "ammo": 0, "essence": 0}
	var surfaces: Array = main.grounds + main.platforms
	var all_on_surface := true
	for chest in main.chests:
		kinds[chest.kind] += 1
		var ok := false
		for rect in surfaces:
			if absf(chest.pos.y - rect.position.y) < 1.0 \
					and chest.pos.x >= rect.position.x \
					and chest.pos.x <= rect.position.x + rect.size.x:
				ok = true
		if not ok:
			all_on_surface = false
			print("  baú fora de superfície: ", chest.kind, " ", chest.pos)
	check(main.chests.size() == 11 and kinds.weapon == 7
		and kinds.ammo == 2 and kinds.essence == 2,
		"11 baús: 7 armas + 2 munição + 2 essência (%s)" % kinds)
	check(all_on_surface, "todos os baús sobre chão/plataforma")
	# Rota alta: subidas entre plataformas vizinhas <= pulo (162px).
	var tops := [640.0]
	for rect in main.platforms:
		tops.append(rect.position.y)
	var max_rise := 0.0
	for i in range(1, tops.size()):
		max_rise = maxf(max_rise, tops[i - 1] - tops[i])
	check(max_rise <= 162.0,
		"maior subida da rota %.0fpx <= pulo 162px" % max_rise)
	# Zumbis: 12, os 9 tipos presentes.
	var types := {}
	for z in get_tree().get_nodes_in_group("enemy"):
		types[z.zombie_type] = true
	check(main.zombies_remaining == 12 and types.size() == 9,
		"12 zumbis, 9 tipos (%d tipos)" % types.size())
	# HUD organizado: grade com margem 24 e painéis alinhados.
	check(main.phase_label.text == main.phase_title
		and main.phase_label.position.x == 856.0,
		"HUD: título da fase no painel superior direito")
	check(main.essence_label.position == Vector2(78, 90)
		and main.zombies_label.text == "Zumbis: 12",
		"HUD: essência e zumbis na mesma linha")
	check(main.weapon_label.position == Vector2(960, 612)
		and main.weapon_hint.position == Vector2(960, 650),
		"HUD: arma e dica alinhadas ao slot")
	check(main.health_label.text == "100 / 100",
		"HUD: vida numérica sobre a barra")
	# Abrir o baú da pistola de verdade (teleporte + E).
	player.global_position = Vector2(450, 640)
	player.velocity = Vector2.ZERO
	await frames(10)
	Input.action_press("interact")
	await frames(3)
	Input.action_release("interact")
	await frames(70)
	check(player.current_weapon == 1,
		"baú da pistola abre e equipa (arma %d)" % player.current_weapon)
	check(main.toast_label.text == "Pistola desbloqueada!",
		"aviso único central: %s" % main.toast_label.text)
	# Escada da quarentena: sobe do chão até a plataforma y280.
	player.global_position = Vector2(2474, 640)
	player.velocity = Vector2.ZERO
	await frames(10)
	Input.action_press("move_up")
	await frames(150)
	Input.action_release("move_up")
	await frames(10)
	check(player.global_position.y < 320.0,
		"escada longa sobe até a quarentena (y=%.0f)"
		% player.global_position.y)
	# Água da ala inundada.
	player.global_position = Vector2(1520, 700)
	player.velocity = Vector2.ZERO
	await frames(20)
	check(player.in_water, "ala inundada: Luna entra na água")
	player.global_position = Vector2(1700, 640)
	player.velocity = Vector2.ZERO
	await frames(15)
	# Checkpoint salva respawn; loja abre/fecha.
	main.activate_checkpoint()
	check(main.checkpoint_active
		and main.respawn_point.distance_to(main.checkpoint_pos) < 30.0,
		"checkpoint do hospital salva o respawn")
	main.open_shop()
	check(main.shop_open and main.shop_layer.visible, "loja abre")
	main.close_shop()
	check(not main.shop_open, "loja fecha")
	# Saída vence a fase.
	player.global_position = Vector2(4460, 640)
	player.velocity = Vector2.ZERO
	await frames(10)
	check(main.victory_shown and main.victory_layer.visible,
		"chegar à saída x4480 vence a Fase 2")
	# Seleção de fase: volta à Fase 1 trocando a cena da fase.
	main.choose_phase(1)
	await frames(10)
	var fresh: Node = null
	for child in get_children():
		if child != main and child.get("phase") == 1:
			fresh = child
	check(fresh != null and fresh.phase_title.begins_with("Fase 1"),
		"seleção troca para a Fase 1 Cidade destruída")
	if fresh:
		check(fresh.zombies_remaining == 9,
			"Fase 1 intacta: 9 zumbis")
		check(fresh.select_layer != null
			and fresh.victory_next_button != null,
			"menu de seleção e botão próxima fase existem")
	if failures.is_empty():
		print("ALL PASS test_fase2")
	else:
		print("FAILURES: ", failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)
