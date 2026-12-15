extends Node2D
## Golpe de cano de metal desenhado por código: o cano gira na mão da
## Luna com um arco de movimento translúcido e some no fim do golpe.
## Se acertar, desenha também um clarão de impacto no ponto do acerto.

const DURATION := 0.20

var facing := 1
var hit_offset := Vector2.ZERO  # posição do impacto relativa ao nó (0 = sem acerto)
var _time := 0.0


func setup(p_facing: int, p_hit_offset: Vector2) -> void:
	facing = p_facing
	hit_offset = p_hit_offset
	scale.x = float(facing)


func _process(delta: float) -> void:
	_time += delta
	if _time >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_time / DURATION, 0.0, 1.0)
	# Acelera no meio do golpe (ease-out no fim).
	var swing := 1.0 - pow(1.0 - t, 2.2)
	var angle := lerpf(-1.85, 0.75, swing)  # de cima para baixo, na frente
	var fade := 1.0 - t * t

	# Arco de movimento (rastro do golpe).
	var arc_color := Color(0.75, 0.9, 1.0, 0.35 * fade)
	draw_arc(Vector2.ZERO, 84.0, -1.85, angle, 24, arc_color, 16.0, true)
	draw_arc(Vector2.ZERO, 84.0, maxf(-1.85, angle - 0.5), angle, 12,
		Color(1, 1, 1, 0.5 * fade), 7.0, true)

	# Cano de metal: cabo com fita, tubo cinza com brilho e ponta.
	var dir := Vector2(cos(angle), sin(angle))
	var side := Vector2(-dir.y, dir.x)
	var grip_end := dir * 26.0
	var tip := dir * 96.0
	draw_line(Vector2.ZERO, grip_end, Color(0.32, 0.22, 0.14, fade), 11.0, true)
	draw_line(grip_end, tip, Color(0.55, 0.58, 0.62, fade), 13.0, true)
	draw_line(grip_end + side * 3.0, tip + side * 3.0,
		Color(0.85, 0.88, 0.92, fade), 4.0, true)
	draw_line(grip_end - side * 4.0, tip - side * 4.0,
		Color(0.3, 0.32, 0.36, fade), 4.0, true)
	draw_circle(tip, 7.5, Color(0.45, 0.48, 0.52, fade))
	draw_circle(tip + side * 2.0, 3.0, Color(0.9, 0.92, 0.95, fade))
	# Ferrugem/manchas do cano improvisado.
	draw_circle(dir * 58.0 + side * 3.0, 3.5, Color(0.55, 0.35, 0.2, 0.8 * fade))
	draw_circle(dir * 78.0 - side * 3.0, 2.8, Color(0.55, 0.35, 0.2, 0.8 * fade))

	# Clarão de impacto onde o cano acertou.
	if hit_offset != Vector2.ZERO:
		var impact_t := clampf(_time / 0.14, 0.0, 1.0)
		var r := lerpf(6.0, 30.0, impact_t)
		var a := (1.0 - impact_t) * 0.9
		for i in 6:
			var ang := TAU * float(i) / 6.0 + 0.4
			var d := Vector2(cos(ang), sin(ang))
			draw_line(hit_offset + d * r * 0.35, hit_offset + d * r,
				Color(1.0, 0.95, 0.7, a), 4.0, true)
		draw_circle(hit_offset, r * 0.32, Color(1, 1, 1, a * 0.8))
