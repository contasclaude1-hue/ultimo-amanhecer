extends Node
var main: Node2D
var player: Node2D

func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"/tmp/gota-" + name + ".png")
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

func _ready() -> void:
	await load_phase(0)
	player.global_position = Vector2(900, 640)
	await wait(0.6)
	await shot("tutorial-sem-gota-sem-laser")
	player.unlock_weapon(1)
	player.equip_weapon(1)
	player.aim_override = Vector2(1, -0.1)
	Input.action_press("attack")
	await wait(0.4)
	await shot("laser-mirando-armada")
	Input.action_release("attack")
	player._aim_hold_timer = 0.0
	player._shoot_anim_timer = 0.0
	await load_phase(2)
	player.global_position = Vector2(900, 640)
	await wait(0.9)
	await shot("hospital-goteira-discreta")
	get_tree().quit()
