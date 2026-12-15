extends Node
## Regressão: mudar a direção da visão rápido não pode deixar a
## Luna girando em loop entre direita e esquerda (bug 15/12/2026).
## Zona morta em torno dela + tempo mínimo entre flips.

var failures: Array[String] = []
var player: Node2D
var main: Node2D


func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failures.append(label)
		print("FAIL: ", label)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func count_flips_during(offsets: Array) -> int:
	# offsets: deslocamento horizontal do mouse em px a cada frame.
	var flips := 0
	var last: int = player.facing
	for off in offsets:
		player.aim_point_override = player.global_position \
			+ Vector2(float(off), -118.0)
		await get_tree().physics_frame
		if player.facing != last:
			flips += 1
			last = player.facing
	return flips


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(3)
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)
		z.global_position = Vector2(3250, 640)
	player.global_position = Vector2(600, 640)
	player.velocity = Vector2.ZERO
	await frames(30)
	# Desbloqueia e equipa a pistola sem passar pelo baú.
	player.unlock_weapon(1)
	player.equip_weapon(1)
	await frames(30)

	# 1) Mouse cruzando o eixo dentro da zona morta (±40px),
	# alternando a cada frame por 1s: nenhum flip.
	player.facing = 1
	var wiggle: Array = []
	for i in 60:
		wiggle.append(40.0 if i % 2 == 0 else -40.0)
	var flips_wiggle := await count_flips_during(wiggle)
	print("flips zona morta: ", flips_wiggle)
	check(flips_wiggle == 0, "mouse na zona morta nao gira a Luna")

	# 2) Cruzamento claro e sustentado: exatamente 1 flip.
	var cross: Array = []
	for i in 30:
		cross.append(-220.0)
	var flips_cross := await count_flips_during(cross)
	print("flips cruzamento claro: ", flips_cross)
	check(flips_cross == 1 and player.facing == -1,
		"cruzamento claro vira uma vez so")

	# 3) Alternância rápida e ampla (+/-220px a cada frame, 1s):
	# tempo mínimo entre flips limita bem abaixo de 60.
	var rapid: Array = []
	for i in 60:
		rapid.append(220.0 if i % 2 == 0 else -220.0)
	var flips_rapid := await count_flips_during(rapid)
	print("flips alternancia rapida ampla: ", flips_rapid)
	check(flips_rapid <= 10, "alternancia rapida nao gira em loop")

	# 4) Andando para a direita com a mira cruzando o eixo dentro
	# da zona morta: movimento manda, sem loop.
	await frames(20)
	player.facing = 1
	Input.action_press("move_right")
	var flips_walk := await count_flips_during(wiggle)
	Input.action_release("move_right")
	print("flips andando + zona morta: ", flips_walk)
	check(flips_walk == 0 and player.facing == 1,
		"andando nao gira com mira na zona morta")

	# 5) Tiro continua na direção da mira após cruzamento claro.
	player.aim_point_override = player.global_position \
		+ Vector2(-260.0, -118.0)
	await frames(20)
	var shots_before: int = player.shots_fired
	player.try_fire()
	await frames(3)
	check(player.shots_fired == shots_before + 1
		and player.facing == -1, "tiro para a esquerda apos virar")

	player.aim_point_override = Vector2.INF
	if failures.is_empty():
		print("ALL PASS")
	else:
		print("FAILURES: ", failures)
	get_tree().quit(0 if failures.is_empty() else 1)
