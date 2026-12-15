extends Node
## Conferência visual da pistola na mão (correção 15/12/2026):
## idle/walk/run equipada, mira horizontal/diagonal, tiro com flash,
## recarga e mira para a esquerda, com zoom de câmera.

var player: Node2D


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(
		"/tmp/arma-mao/%s.png" % name)
	print("SHOT ", name)


func _ready() -> void:
	Engine.max_fps = 60
	DirAccess.make_dir_recursive_absolute("/tmp/arma-mao")
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(0.4)
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)
		z.global_position = Vector2(3000, 640)
	player.global_position = Vector2(600, 640)
	player.velocity = Vector2.ZERO
	player.unlock_pistol()
	player.aim_override = Vector2(1, -0.05)
	var cam: Camera2D = player.get_node("Camera2D")
	cam.zoom = Vector2(2.0, 2.0)
	cam.position_smoothing_enabled = false
	await wait(0.8)
	await shot("01-idle-equipada")
	# Walk equipada (Ctrl + direita).
	Input.action_press("walk")
	Input.action_press("move_right")
	await wait(0.85)
	await shot("02-walk-equipada")
	Input.action_release("walk")
	# Run equipada.
	await wait(0.55)
	await shot("03-run-equipada")
	Input.action_release("move_right")
	player.velocity = Vector2.ZERO
	await wait(0.5)
	# Mira horizontal / diagonal cima / diagonal baixo (pose shoot).
	player.aim_override = Vector2(1, -0.05)
	player._aim_hold_timer = 5.0
	await wait(0.35)
	await shot("04-mira-horizontal")
	player.aim_override = Vector2(1, -0.85)
	player._aim_hold_timer = 5.0
	await wait(0.35)
	await shot("05-mira-diagonal-cima")
	player.aim_override = Vector2(1, 0.85)
	player._aim_hold_timer = 5.0
	await wait(0.35)
	await shot("06-mira-diagonal-baixo")
	# Atirando (flash na boca do cano).
	player.aim_override = Vector2(1, -0.15)
	player.fire_timer = 0.0
	player.try_fire()
	# Captura imediata, com o flash ainda aceso e o braço estendido.
	get_viewport().get_texture().get_image().save_png(
		"/tmp/arma-mao/07-atirando.png")
	print("SHOT 07-atirando")
	await wait(0.8)
	# Recarregando (arma abaixada nas mãos).
	player.ammo_mag = 5
	player.start_reload()
	await wait(0.55)
	await shot("08-recarregando")
	await wait(1.0)
	# Mirando para a esquerda (espelho).
	player.aim_override = Vector2(-1, -0.3)
	player.facing = -1
	player.sprite.flip_h = true
	player._aim_hold_timer = 5.0
	await wait(0.4)
	await shot("09-mira-esquerda")
	# Idle equipada para a esquerda.
	player._aim_hold_timer = 0.0
	await wait(0.6)
	await shot("10-idle-esquerda")
	print("CAPTURA ARMA NA MAO OK")
	get_tree().quit(0)
