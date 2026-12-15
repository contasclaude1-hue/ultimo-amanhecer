extends Node
## Capturas reais do rework: baú+escada e piscina (rodar com Xvfb).
func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.6).timeout
	var player = main.get_node("Player")
	# Luna subindo a escada (x=620), baú à esquerda (x=360).
	player.global_position = Vector2(620, 640)
	player.velocity = Vector2.ZERO
	Input.action_press("move_up")
	await get_tree().create_timer(0.45).timeout
	Input.action_release("move_up")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"/home/hatch/workspace/goals/jogo-2d-a-mensageira-da-cura/files/rework-screenshot-escada-bau.png")
	# Luna nadando na piscina do buraco (x1300-1450).
	player._set_climbing(false)
	player.global_position = Vector2(1375, 790)
	player.velocity = Vector2.ZERO
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"/home/hatch/workspace/goals/jogo-2d-a-mensageira-da-cura/files/rework-screenshot-agua.png")
	print("CAPTURAS REWORK OK")
	get_tree().quit(0)
