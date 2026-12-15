extends Node
## Animações de 12 quadros: idle cicla sem salto, soco/chute 12 quadros.
var failures: Array[String] = []
func check(cond: bool, label: String) -> void:
	if cond: print("PASS: ", label)
	else:
		failures.append(label); print("FAIL: ", label)
func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var player = main.get_node("Player")
	var sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
	check(sprite.sprite_frames.get_frame_count("idle") == 12, "idle tem 12 quadros")
	check(sprite.sprite_frames.get_frame_count("punch") == 12, "soco tem 12 quadros")
	check(sprite.sprite_frames.get_frame_count("kick") == 12, "chute tem 12 quadros")
	check(absf(sprite.sprite_frames.get_animation_speed("idle") - 10.0) < 0.01, "idle a 10fps")
	check(absf(sprite.sprite_frames.get_animation_speed("punch") - 24.0) < 0.01, "soco a 24fps")
	check(absf(sprite.sprite_frames.get_animation_speed("kick") - 24.0) < 0.01, "chute a 24fps")
	# Idle ciclando: observa quadros distintos e posição estável.
	for i in 30: await get_tree().physics_frame
	var pos0: Vector2 = player.global_position
	var seen := {}
	sprite.play("idle")
	for i in 90:  # 1.5s de fisica > ciclo de 1.2s a 10fps
		await get_tree().physics_frame
		seen[sprite.frame] = true
	check(seen.size() >= 10, "idle ciclou quadros distintos (%d)" % seen.size())
	check(player.global_position.distance_to(pos0) < 2.0, "idle sem salto de posicao (%.2f px)" % player.global_position.distance_to(pos0))
	print("RESULT: ", "ALL PASS" if failures.is_empty() else "FAILURES %s" % str(failures))
	get_tree().quit(0 if failures.is_empty() else 1)
