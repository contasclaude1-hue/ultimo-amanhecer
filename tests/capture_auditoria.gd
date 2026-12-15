extends Node
## Auditoria visual (rework fases/tutorial): screenshots por trecho
## das Fases 1 e 2 em /tmp/auditoria-f<1|2>-x<pos>.png (Xvfb).

var main: Node2D
var player: Node2D


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"/tmp/auditoria-" + name + ".png")
	print("SHOT ", name)


func run_phase(phase_no: int, spots: Array) -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.phase = phase_no
	main.start_with_menu = false
	add_child(main)
	await wait(0.8)
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)
	for x in spots:
		player.global_position = Vector2(x, 620)
		player.velocity = Vector2.ZERO
		await wait(0.7)
		await shot("f%d-x%d" % [phase_no, int(x)])
	main.queue_free()
	await wait(0.4)


func _ready() -> void:
	await run_phase(1, [300, 900, 1400, 2000, 2600, 3150])
	await run_phase(2, [300, 1000, 1750, 2450, 3150, 3850, 4400])
	print("AUDITORIA OK")
	get_tree().quit(0)
