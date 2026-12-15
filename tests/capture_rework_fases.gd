extends Node
## Conferência visual do rework fases/tutorial: menu, tutorial,
## Fases 1/2 reorganizadas (rodar com Xvfb).
var main: Node2D
var player: Node2D


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"/tmp/rework-" + name + ".png")
	print("SHOT ", name)


func load_phase(n: int, menu: bool = false) -> void:
	if is_instance_valid(main):
		get_tree().paused = false
		main.queue_free()
		await wait(0.4)
	main = load("res://scenes/main.tscn").instantiate()
	main.phase = n
	if menu:
		main.set_meta("force_menu", true)
	else:
		main.start_with_menu = false
	add_child(main)
	await wait(0.9)
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)


func _ready() -> void:
	await load_phase(1, true)
	await shot("menu")
	await load_phase(0)
	await shot("tutorial-inicio")
	player.global_position = Vector2(2980, 620)
	main.tutorial_step = 7
	main._tutorial_show_step()
	await wait(0.8)
	await shot("tutorial-combate")
	await load_phase(1)
	await wait(2.8)
	await shot("fase1-inicio")
	player.global_position = Vector2(2000, 620)
	await wait(0.8)
	await shot("fase1-meio")
	await load_phase(2)
	await wait(2.8)
	await shot("fase2-inicio")
	player.global_position = Vector2(3850, 620)
	await wait(0.8)
	await shot("fase2-meio")
	print("CAPTURE REWORK FASES OK")
	get_tree().quit(0)
