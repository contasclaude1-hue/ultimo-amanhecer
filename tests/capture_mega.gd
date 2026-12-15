extends Node
var main: Node2D
var player: Node2D

func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/mega-" + name + ".png")
	print("SHOT ", name)

func load_phase(n: int) -> void:
	if is_instance_valid(main):
		main.queue_free()
		await wait(0.3)
	main = load("res://scenes/main.tscn").instantiate()
	main.phase = n
	main.start_with_menu = false
	add_child(main)
	await wait(0.8)
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)
		z.health = 10000

func _ready() -> void:
	await load_phase(0)
	await shot("tutorial")
	await load_phase(1)
	player.unlock_weapon(4)
	player.equip_weapon(4)
	player.money = 320
	player.essence = 9
	player.aim_override = Vector2(1, -0.15)
	player.global_position = Vector2(600, 640)
	await wait(0.7)
	player.fire_timer = 0.0
	player.try_fire()
	await wait(0.05)
	await shot("fase1-laser-direita")
	player.aim_override = Vector2(-1, -0.15)
	await wait(0.5)
	player.fire_timer = 0.0
	player.try_fire()
	await wait(0.05)
	await shot("fase1-laser-esquerda")
	for n in [3, 5, 6, 8]:
		await load_phase(n)
		player.global_position = Vector2(900, 640)
		await wait(0.7)
		await shot("fase%d" % n)
		player.global_position = Vector2(main.exit_x - 500, 640)
		await wait(0.7)
		await shot("fase%d-fim" % n)
	main.show_options()
	await wait(0.5)
	await shot("opcoes")
	get_tree().quit()
