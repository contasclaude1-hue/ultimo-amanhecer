extends Node
var main: Node2D
var player: Node2D

func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/mundo-" + name + ".png")
	print("SHOT ", name)

func goto(x: float, y: float = 640.0) -> void:
	player.global_position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	await wait(0.7)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp")
	main = load("res://scenes/main.tscn").instantiate()
	main.set_meta("force_menu", true)
	add_child(main)
	await wait(0.6)
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)
	await shot("menu")
	main.start_game()
	await wait(1.0)
	await shot("spawn")
	await goto(620)
	await shot("escada")
	await goto(1375, 760)
	await wait(0.8)
	await shot("agua")
	await goto(1250)
	main.activate_checkpoint()
	await wait(0.5)
	await shot("checkpoint")
	await goto(1850)
	await shot("loja")
	main.open_shop()
	await wait(0.4)
	await shot("loja-tela")
	main.close_shop()
	main.toggle_pause()
	await wait(0.4)
	await shot("pausa")
	get_tree().quit()
