extends Node
## Captura screenshots reais: Luna parada (idle) e golpe de cano no zumbi.

func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.2).timeout
	var player = main.get_node("Player")
	player.global_position = Vector2(300, 640)
	player.velocity = Vector2.ZERO
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"/home/hatch/workspace/goals/jogo-2d-a-mensageira-da-cura/files/etapa2-idle-screenshot.png")
	# Golpe de cano num zumbi colado na frente.
	var zombie = get_tree().get_nodes_in_group("enemy")[0]
	zombie.speed_factor = 0.0
	zombie.global_position = player.global_position + Vector2(72, 0)
	player.facing = 1
	player.melee_timer = 0.0
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1100, 360)
	motion.global_position = Vector2(1100, 360)
	Input.parse_input_event(motion)
	await get_tree().physics_frame
	Input.action_press("attack")
	await get_tree().create_timer(0.055).timeout
	Input.action_release("attack")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"/home/hatch/workspace/goals/jogo-2d-a-mensageira-da-cura/files/etapa2-cano-screenshot.png")
	print("CAPTURAS OK")
	get_tree().quit(0)
