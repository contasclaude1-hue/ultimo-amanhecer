extends Node
## Idle calmo: 60 quadros a 15fps (ciclo de 4s), sem pulso por código.
## Escala, posição e rotação do sprite devem ficar estáveis parada;
## o movimento vive só nos quadros desenhados.

var failures: Array[String] = []

func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failures.append(label)
		print("FAIL: ", label)

func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var player = main.get_node("Player")
	var sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
	player.global_position = Vector2(300, 620)
	for i in 60:
		await get_tree().physics_frame
	check(sprite.animation == "idle", "parada usa idle (%s)" % sprite.animation)
	check(sprite.sprite_frames.get_frame_count("idle") == 60, "idle 60 quadros")
	check(absf(sprite.sprite_frames.get_animation_speed("idle") - 60.0) < 0.01,
		"idle 60fps (bounce guarda 1 ciclo/s)")

	var pos0: Vector2 = player.global_position
	var seen := {}
	var scale_min := Vector2(99, 99)
	var scale_max := Vector2(-99, -99)
	var y_min := 999.0
	var y_max := -999.0
	var rot_max := 0.0
	sprite.play("idle")
	for i in 75:  # > 1s: ciclo completo do bounce
		await get_tree().physics_frame
		seen[sprite.frame] = true
		scale_min.x = minf(scale_min.x, sprite.scale.x)
		scale_min.y = minf(scale_min.y, sprite.scale.y)
		scale_max.x = maxf(scale_max.x, sprite.scale.x)
		scale_max.y = maxf(scale_max.y, sprite.scale.y)
		y_min = minf(y_min, sprite.position.y)
		y_max = maxf(y_max, sprite.position.y)
		rot_max = maxf(rot_max, absf(sprite.rotation))
	check(seen.size() >= 58, "idle ciclou os quadros (%d vistos)" % seen.size())
	check(player.global_position.distance_to(pos0) < 2.0,
		"Luna parada nao anda (desvio %.2fpx)" % player.global_position.distance_to(pos0))
	check(scale_max.x - scale_min.x < 0.002 and scale_max.y - scale_min.y < 0.002,
		"sem pulso de escala parada (dx %.4f dy %.4f)" % [scale_max.x - scale_min.x, scale_max.y - scale_min.y])
	check(y_max - y_min < 0.5,
		"sem oscilacao vertical parada (%.2fpx)" % (y_max - y_min))
	check(rot_max < 0.002, "sem inclinacao ritmica parada (%.4f rad)" % rot_max)

	print("RESULT: ", "ALL PASS" if failures.is_empty() else "FAILURES %s" % str(failures))
	get_tree().quit(0 if failures.is_empty() else 1)
