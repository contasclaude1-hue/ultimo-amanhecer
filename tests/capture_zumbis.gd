extends Node
## Vídeo de prova dos zumbis novos (Xvfb, 60fps): comum patrulha,
## alerta, persegue e ataca; Luna atira 2x e ele morre com animação;
## enfermeira morre no combo; corredor persegue rápido; cuspidor
## cospe; explosivo explode; tanque/blindado/mutante/rastejante em
## perseguição.

var capturing := false
var frame_no := 0


func _process(_delta: float) -> void:
	if capturing:
		get_viewport().get_texture().get_image().save_jpg(
			"/tmp/zumbis-frames/%04d.jpg" % frame_no)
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
	DirAccess.make_dir_recursive_absolute("/tmp/zumbis-frames")
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(0.4)
	var player = main.get_node("Player")
	var by_type := {}
	for z in get_tree().get_nodes_in_group("enemy"):
		by_type[z.zombie_type] = z
		z.set_physics_process(false)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1000, 300)
	motion.global_position = Vector2(1000, 300)
	Input.parse_input_event(motion)

	# Comum: patrulha, percebe, persegue e ataca.
	var comum = by_type["comum"]
	comum.set_physics_process(true)
	comum.spawn_timer = 0.0
	comum.global_position = Vector2(980, 640)
	player.global_position = Vector2(620, 640)
	player.velocity = Vector2.ZERO
	capturing = true
	await wait(1.6)  # patrulha
	player.global_position = comum.global_position + Vector2(-280, 0)
	player.velocity = Vector2.ZERO
	await wait(2.6)  # alerta + perseguição
	player.global_position = comum.global_position + Vector2(-62, 0)
	player.velocity = Vector2.ZERO
	player.invincible_timer = 0.0
	await wait(1.6)  # ataque com antecipação

	# Luna saca a pistola e mata o comum com 2 tiros.
	player.unlock_pistol()
	player.global_position = comum.global_position + Vector2(-260, 0)
	player.velocity = Vector2.ZERO
	comum.set_physics_process(false)
	comum.health = 30
	comum.dead = false
	player.aim_override = Vector2(1, -0.2)
	await wait(0.5)
	await click()
	await wait(0.6)
	await click()
	await wait(1.8)  # morte completa + drop

	# Enfermeira morre no combo soco/soco/chute.
	var enf = by_type["comum_enfermeira"]
	player.equip_weapon(0)
	player.aim_override = Vector2.ZERO
	player.global_position = Vector2(500, 640)
	player.velocity = Vector2.ZERO
	player.facing = 1
	enf.global_position = Vector2(578, 640)
	enf.health = 30
	await wait(0.4)
	for golpe in 3:
		await click()
		await wait(0.58)
		if is_instance_valid(enf) and not enf.dead:
			enf.global_position = player.global_position + Vector2(78, 0)
			enf.stagger_timer = 0.0
	await wait(1.6)

	# Corredor persegue rápido; raspão de cuspe do cuspidor.
	var corredor = by_type["corredor"]
	corredor.set_physics_process(true)
	corredor.spawn_timer = 0.0
	corredor.aggro = true
	corredor.alert_timer = 0.0
	corredor.global_position = Vector2(980, 640)
	player.global_position = Vector2(620, 640)
	player.velocity = Vector2.ZERO
	player.health = 100
	await wait(1.8)
	corredor.set_physics_process(false)
	var cusp = by_type["cuspidor"]
	cusp.set_physics_process(true)
	cusp.spawn_timer = 0.0
	cusp.aggro = true
	cusp.alert_timer = 0.0
	cusp.attack_timer = 0.0
	cusp.global_position = Vector2(950, 640)
	player.global_position = Vector2(640, 640)
	player.velocity = Vector2.ZERO
	player.invincible_timer = 0.0
	await wait(2.2)  # cuspe em arco
	cusp.set_physics_process(false)

	# Explosivo morre de tiro e explode (Luna longe, segura).
	var expl = by_type["explosivo"]
	player.equip_weapon(1)
	player.global_position = Vector2(620, 640)
	player.velocity = Vector2.ZERO
	expl.global_position = Vector2(900, 640)
	expl.health = 15
	player.aim_override = Vector2(1, -0.2)
	player.fire_timer = 0.0
	await wait(0.4)
	await click()
	await wait(2.0)

	# Desfile final: rastejante, blindado, tanque e mutante perseguindo.
	player.aim_override = Vector2.ZERO
	player.global_position = Vector2(560, 640)
	player.velocity = Vector2.ZERO
	var x := 820.0
	for tipo in ["rastejante", "blindado", "tanque", "mutante_especial"]:
		var z = by_type[tipo]
		z.set_physics_process(true)
		z.spawn_timer = 0.0
		z.aggro = true
		z.alert_timer = 0.0
		z.global_position = Vector2(x, 640)
		x += 150.0
	await wait(2.4)
	capturing = false
	print("CAPTURA ZUMBIS OK quadros=", frame_no)
	get_tree().quit(0)
