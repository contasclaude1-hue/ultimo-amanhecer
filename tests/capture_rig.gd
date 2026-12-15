extends Node
## Prova visual P0: captura frames a 60fps (idle/walk/run/transições
## + zoom) para montar MP4 fiel com ffmpeg. Rodar com Xvfb.
var frame := 0
var capturing := false
var player: Node


func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	player = main.get_node("Player")
	for enemy in get_tree().get_nodes_in_group("enemy"):
		enemy.queue_free()
	DirAccess.make_dir_recursive_absolute("/home/hatch/workspace/goals/jogo-2d-a-mensageira-da-cura/hidden_files/rig-frames")
	capturing = true
	# Idle: 3 ciclos (~3,15s)
	await get_tree().create_timer(3.15).timeout
	# Walk para a direita (Ctrl+A/D)
	Input.action_press("walk")
	Input.action_press("move_right")
	await get_tree().create_timer(1.8).timeout
	Input.action_release("move_right")
	Input.action_release("walk")
	await get_tree().create_timer(1.05).timeout  # idle
	# Run para a direita
	Input.action_press("move_right")
	await get_tree().create_timer(1.65).timeout
	Input.action_release("move_right")
	await get_tree().create_timer(1.05).timeout  # idle
	# Zoom: câmera 2x, idle + walk curto
	var cam: Camera2D = player.get_node("Camera2D")
	cam.zoom = Vector2(2.2, 2.2)
	await get_tree().create_timer(2.1).timeout
	Input.action_press("walk")
	Input.action_press("move_left")
	await get_tree().create_timer(1.8).timeout
	Input.action_release("move_left")
	Input.action_release("walk")
	await get_tree().create_timer(1.05).timeout
	capturing = false
	print("CAPTURA RIG OK frames=", frame)
	get_tree().quit(0)


func _process(_delta: float) -> void:
	if not capturing:
		return
	var img := get_viewport().get_texture().get_image()
	img.save_jpg("/home/hatch/workspace/goals/jogo-2d-a-mensageira-da-cura/hidden_files/rig-frames/f%04d.jpg" % frame, 0.85)
	frame += 1
