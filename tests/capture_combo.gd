extends Node
func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	var player = main.get_node("Player")
	player.global_position = Vector2(300, 640)
	player.velocity = Vector2.ZERO
	var zombie = get_tree().get_nodes_in_group("enemy")[0]
	zombie.speed_factor = 0.0
	zombie.health = 500
	zombie.global_position = player.global_position + Vector2(85, 0)
	player.facing = 1
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1100, 360)
	motion.global_position = Vector2(1100, 360)
	Input.parse_input_event(motion)
	await get_tree().create_timer(0.4).timeout
	player.global_position = Vector2(300, 640)
	zombie.global_position = Vector2(385, 640)
	Input.action_press("attack")
	await get_tree().physics_frame
	Input.action_release("attack")
	await get_tree().create_timer(0.22).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"/home/hatch/workspace/goals/jogo-2d-a-mensageira-da-cura/files/etapa2-soco-screenshot.png")
	# Avanca o combo ate o chute.
	for golpe in 2:
		await get_tree().create_timer(0.3).timeout
		zombie.global_position = player.global_position + Vector2(90, 0)
		Input.action_press("attack")
		await get_tree().physics_frame
		Input.action_release("attack")
	await get_tree().create_timer(0.28).timeout
	zombie.global_position = player.global_position + Vector2(95, 0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"/home/hatch/workspace/goals/jogo-2d-a-mensageira-da-cura/files/etapa2-chute-screenshot.png")
	print("CAPTURAS OK")
	get_tree().quit(0)
