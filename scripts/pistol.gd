extends Node2D
## Pistola desenhada por código em proporção realista: ~25px de
## comprimento na tela (Luna ~167px => ~16% da altura, pistola de mão
## de ~20cm numa pessoa de ~170cm). Aponta para +x.
## Origem = centro da mão/empunhadura. A palma e os dedos desenhados
## sobre o punho são a mão da Luna segurando a arma (cobrem o punho
## fechado/aberto do sprite, sem terceira mão). Sem dedos (ícone de
## HUD/baú), é só a arma, um pouco maior para leitura.

var flash_time := 0.0  # clarão do cano (muzzle flash)
var recoil := 0.0  # recuo visual 0..1, decai sozinho
var show_fingers := true

const LENGTH_PX := 25.0  # comprimento total desenhado (x -7..18)
const STEEL := Color(0.15, 0.16, 0.19)
const STEEL_LIGHT := Color(0.3, 0.32, 0.36)
const STEEL_EDGE := Color(0.58, 0.61, 0.66)
const OUTLINE := Color(0.07, 0.07, 0.09)
const GRIP := Color(0.34, 0.21, 0.13)
const GRIP_DARK := Color(0.23, 0.14, 0.09)
const SKIN := Color(0.88, 0.64, 0.48)
const SKIN_DARK := Color(0.74, 0.51, 0.38)
const SKIN_EDGE := Color(0.52, 0.34, 0.24)
const ACCENT := Color(0.35, 0.85, 0.95)  # ciano dos frascos/veias


func fire_flash() -> void:
	flash_time = 0.055
	recoil = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if flash_time > 0.0 or recoil > 0.0:
		flash_time -= delta
		recoil = maxf(recoil - delta * 7.0, 0.0)
		queue_redraw()


func muzzle_local() -> Vector2:
	return Vector2(19.0 - recoil * 2.0, -3.6)


func ejection_local() -> Vector2:
	return Vector2(3.0 - recoil * 2.0, -7.0)


func _poly(points: Array, color: Color, outline: bool = true) -> void:
	var pts := PackedVector2Array()
	for p in points:
		pts.append(p)
	draw_colored_polygon(pts, color)
	if outline and pts.size() > 2:
		var loop := pts.duplicate()
		loop.append(pts[0])
		draw_polyline(loop, OUTLINE, 1.1, true)


func _draw() -> void:
	var kick := -recoil * 2.0
	var lift := -recoil * 1.0
	# Palma da mão atrás da empunhadura (cobre o punho do sprite e
	# conecta o pulso à arma; sem ela a arma parece flutuar).
	if show_fingers:
		# Punho fechado em volta da empunhadura: cobre a mão aberta
		# da pose shoot (dedos atrás da arma) e o punho da guarda.
		var fist := PackedVector2Array()
		for i in 16:
			var a := TAU * float(i) / 16.0
			fist.append(Vector2(2.0 + kick, -1.0) +
				Vector2(cos(a) * 10.0, sin(a) * 9.0))
		draw_colored_polygon(fist, SKIN_DARK)
		var loop := fist.duplicate()
		loop.append(fist[0])
		draw_polyline(loop, SKIN_EDGE, 1.1, true)
		# Nós dos dedos sobre o ferrolho traseiro.
		for i in 3:
			draw_circle(Vector2(-3.5 + float(i) * 3.4 + kick, -6.2),
				2.1, SKIN if i % 2 == 0 else SKIN_DARK)
	# Empunhadura inclinada descendo do ferrolho, dentro da mão.
	_poly([Vector2(-4 + kick, -2 + lift), Vector2(3 + kick, -2 + lift),
		Vector2(0.5 + kick, 8.2), Vector2(-6.5 + kick, 8.2)], GRIP)
	_poly([Vector2(-4 + kick, -2 + lift), Vector2(-1.5 + kick, -2 + lift),
		Vector2(-4 + kick, 8.2), Vector2(-6.5 + kick, 8.2)], GRIP_DARK,
		false)
	# Base do carregador.
	_poly([Vector2(-7 + kick, 7.8), Vector2(1 + kick, 7.8),
		Vector2(1.5 + kick, 10.0), Vector2(-7.5 + kick, 10.0)], STEEL)
	# Guarda-mato + gatilho.
	draw_arc(Vector2(6 + kick, 0.5 + lift), 3.6, -0.5, PI * 0.95, 12,
		STEEL, 1.6, true)
	draw_line(Vector2(4.5 + kick, -1.5 + lift),
		Vector2(5.5 + kick, 2 + lift), STEEL_EDGE, 1.3, true)
	# Armação sob o ferrolho.
	_poly([Vector2(-5 + kick, -2.5 + lift), Vector2(14 + kick, -2.2 + lift),
		Vector2(14 + kick, 0.2 + lift), Vector2(2 + kick, 0.5 + lift),
		Vector2(-1 + kick, -0.5 + lift), Vector2(-5 + kick, -0.5 + lift)],
		STEEL_LIGHT)
	# Ferrolho (slide) com chanfro na boca do cano.
	_poly([Vector2(-6 + kick, -6.2 + lift), Vector2(15 + kick, -6.2 + lift),
		Vector2(18 + kick, -4.2 + lift), Vector2(18 + kick, -2.2 + lift),
		Vector2(-6 + kick, -2.2 + lift)], STEEL)
	# Luz no topo do ferrolho.
	draw_line(Vector2(-5.5 + kick, -5.7 + lift),
		Vector2(14.5 + kick, -5.7 + lift), STEEL_EDGE, 1.2, true)
	# Serrilhado traseiro.
	for i in 3:
		var x := -4.5 + float(i) * 1.8 + kick
		draw_line(Vector2(x, -5.8 + lift), Vector2(x - 0.8, -3.2 + lift),
			STEEL_EDGE, 0.9, true)
	# Janela de ejeção com latão.
	_poly([Vector2(2 + kick, -6.2 + lift), Vector2(8 + kick, -6.2 + lift),
		Vector2(8 + kick, -3.8 + lift), Vector2(2 + kick, -3.8 + lift)],
		Color(0.08, 0.08, 0.1), false)
	draw_rect(Rect2(3.5 + kick, -5.8 + lift, 3.2, 1.6),
		Color(0.85, 0.62, 0.25))
	# Cão atrás + miras (ponto ciano na massa de mira).
	_poly([Vector2(-8 + kick, -6.5 + lift), Vector2(-5.5 + kick, -7 + lift),
		Vector2(-5.5 + kick, -3.5 + lift), Vector2(-7.5 + kick, -3 + lift)],
		STEEL_LIGHT)
	draw_rect(Rect2(-5.5 + kick, -7.9 + lift, 2.6, 1.8), STEEL)
	draw_rect(Rect2(14.8 + kick, -7.9 + lift, 1.8, 1.8), STEEL)
	draw_circle(Vector2(15.7 + kick, -7.0 + lift), 0.9, ACCENT)
	# Boca do cano.
	draw_circle(Vector2(18 + kick, -3.4 + lift), 1.3,
		Color(0.04, 0.04, 0.05))
	# Dedos enrolados na frente da empunhadura + polegar na lateral:
	# é a mão dela segurando, por cima do punho.
	if show_fingers:
		for i in 3:
			var fy := -0.5 + float(i) * 3.1
			var fx := 1.8 - float(i) * 0.7 + kick
			_poly([Vector2(fx - 4.6, fy), Vector2(fx + 1.6, fy + 0.5),
				Vector2(fx + 1.2, fy + 2.9), Vector2(fx - 5.0, fy + 2.5)],
				SKIN if i % 2 == 0 else SKIN_DARK)
		_poly([Vector2(-5 + kick, -2.5 + lift), Vector2(1 + kick, -1.2 + lift),
			Vector2(0.4 + kick, 1.6 + lift), Vector2(-5.6 + kick, 1.0 + lift)],
			SKIN)
	# Muzzle flash proporcional à arma (não um canhão de luz).
	if flash_time > 0.0:
		var m := Vector2(19.5 + kick, -3.4 + lift)
		var s := 1.0 + randf_range(-0.15, 0.3)
		draw_circle(m, 7.0 * s, Color(1.0, 0.62, 0.15, 0.35))
		var star := PackedVector2Array()
		var spikes := [17.0, 5.0, 10.0, 4.5, 8.0, 4.5, 10.0, 5.0]
		for i in spikes.size():
			var a := TAU * float(i) / float(spikes.size())
			star.append(m + Vector2(cos(a), sin(a) * 0.62) * spikes[i] * s)
		draw_colored_polygon(star, Color(1.0, 0.78, 0.25, 0.95))
		draw_circle(m, 3.4 * s, Color(1.0, 0.95, 0.75, 1.0))
