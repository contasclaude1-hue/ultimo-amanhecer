extends Node
var failures: Array[String] = []
func check(cond: bool, label: String) -> void:
	if cond: print("PASS: ", label)
	else: failures.append(label); print("FAIL: ", label)
func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	await get_tree().physics_frame; await get_tree().physics_frame
	var player = main.get_node("Player"); var sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
	check(sprite.sprite_frames.get_frame_count("idle") == 60, "idle 60 quadros")
	check(sprite.sprite_frames.get_frame_count("run") == 30, "run 30 quadros")
	check(sprite.sprite_frames.get_frame_count("punch") == 30, "punch 30 quadros")
	check(sprite.sprite_frames.get_frame_count("kick") == 30, "kick 30 quadros")
	check(absf(sprite.sprite_frames.get_animation_speed("idle") - 60.0) < 0.01, "idle 60fps guarda")
	check(absf(sprite.sprite_frames.get_animation_speed("punch") - 60.0) < 0.01, "punch 60fps")
	for i in 30: await get_tree().physics_frame
	var pos0: Vector2 = player.global_position; var seen := {}; sprite.play("idle")
	for i in 75:
		await get_tree().physics_frame; seen[sprite.frame] = true
	check(seen.size() >= 55, "idle ciclou quadros (%d)" % seen.size())
	check(player.global_position.distance_to(pos0) < 2.0, "idle sem salto")
	print("RESULT: ", "ALL PASS" if failures.is_empty() else "FAILURES %s" % str(failures))
	get_tree().quit(0 if failures.is_empty() else 1)
