extends Node2D
## Pistola desenhada por código (polígonos), apontando para +x.
## Origem = centro do punho/empunhadura, para ancorar na mão da Luna
## e rotacionar para a mira do mouse sem "terceira mão": os dedos
## desenhados sobre a empunhadura são a mão dela segurando a arma.
## Também serve de ícone (HUD/baú) em escala menor.

var flash_time := 0.0  # clarão do cano (muzzle flash)
var recoil := 0.0  # recuo visual 0..1, decai sozinho
var show_fingers := true

const STEEL := Color(0.16, 0.17, 0.2)
const STEEL_LIGHT := Color(0.32, 0.34, 0.38)
const STEEL_EDGE := Color(0.55, 0.58, 0.63)
const GRIP := Color(0.32, 0.2, 0.13)
const GRIP_DARK := Color(0.22, 0.13, 0.09)
const SKIN := Color(0.87, 0.63, 0.47)
const SKIN_DARK := Color(0.72, 0.5, 0.37)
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
	return Vector2(46.0 - recoil * 5.0, -6.0)


func _draw() -> void:
	var kick := -recoil * 5.0
	var lift := -recoil * 2.5
	# Sombra suave sob a arma (separa do fundo).
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10 + kick, 16), Vector2(42 + kick, 16),
		Vector2(46 + kick, 21), Vector2(-6 + kick, 21)]),
		Color(0, 0, 0, 0.18))
	# Empunhadura inclinada (atrás, descendo do ferrolho).
	draw_colored_polygon(PackedVector2Array([
		Vector2(-8 + kick, -4 + lift), Vector2(4 + kick, -4 + lift),
		Vector2(0 + kick, 20), Vector2(-13 + kick, 20)]), GRIP)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-8 + kick, -4 + lift), Vector2(-3 + kick, -4 + lift),
		Vector2(-7 + kick, 20), Vector2(-13 + kick, 20)]), GRIP_DARK)
	# Base do carregador.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-14 + kick, 19), Vector2(1 + kick, 19),
		Vector2(2 + kick, 24), Vector2(-15 + kick, 24)]), STEEL)
	# Guarda-mato + gatilho.
	draw_arc(Vector2(9 + kick, 3 + lift), 7.5, -0.4, PI * 0.95, 14,
		STEEL, 2.6)
	draw_line(Vector2(7 + kick, -2 + lift), Vector2(9 + kick, 5 + lift),
		STEEL_EDGE, 2.2)
	# Corpo/armação sob o ferrolho.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-9 + kick, -5 + lift), Vector2(34 + kick, -5 + lift),
		Vector2(34 + kick, 1 + lift), Vector2(2 + kick, 1 + lift),
		Vector2(-2 + kick, -1 + lift), Vector2(-9 + kick, -1 + lift)]),
		STEEL_LIGHT)
	# Ferrolho (slide) com chanfro na boca do cano.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10 + kick, -13 + lift), Vector2(38 + kick, -13 + lift),
		Vector2(45 + kick, -8 + lift), Vector2(45 + kick, -4 + lift),
		Vector2(-10 + kick, -4 + lift)]), STEEL)
	# Faixa de luz no topo do ferrolho.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10 + kick, -13 + lift), Vector2(38 + kick, -13 + lift),
		Vector2(41 + kick, -10.5 + lift), Vector2(-10 + kick, -10.5 + lift)]),
		STEEL_EDGE)
	# Serrilhado traseiro do ferrolho.
	for i in 4:
		var x := -8.0 + float(i) * 3.2 + kick
		draw_line(Vector2(x, -9.5 + lift), Vector2(x - 1.5, -5 + lift),
			STEEL_EDGE, 1.4)
	# Janela de ejeção + cápsula no ferrolho.
	draw_colored_polygon(PackedVector2Array([
		Vector2(8 + kick, -11 + lift), Vector2(20 + kick, -11 + lift),
		Vector2(20 + kick, -6 + lift), Vector2(8 + kick, -6 + lift)]),
		Color(0.08, 0.08, 0.1))
	draw_colored_polygon(PackedVector2Array([
		Vector2(11 + kick, -10 + lift), Vector2(17 + kick, -10 + lift),
		Vector2(17 + kick, -7 + lift), Vector2(11 + kick, -7 + lift)]),
		Color(0.85, 0.62, 0.25))
	# Cão (hammer) atrás.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-13 + kick, -12 + lift), Vector2(-8 + kick, -13 + lift),
		Vector2(-8 + kick, -7 + lift), Vector2(-12 + kick, -6 + lift)]),
		STEEL_LIGHT)
	# Alça e massa de mira com ponto ciano.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-9 + kick, -16 + lift), Vector2(-4 + kick, -16 + lift),
		Vector2(-4 + kick, -13 + lift), Vector2(-9 + kick, -13 + lift)]),
		STEEL)
	draw_colored_polygon(PackedVector2Array([
		Vector2(37 + kick, -16 + lift), Vector2(40 + kick, -16 + lift),
		Vector2(40 + kick, -13 + lift), Vector2(37 + kick, -13 + lift)]),
		STEEL)
	draw_circle(Vector2(38.5 + kick, -14.5 + lift), 1.6, ACCENT)
	# Boca do cano.
	draw_circle(Vector2(45 + kick, -6 + lift), 2.4, Color(0.05, 0.05, 0.06))
	# Dedos da Luna enrolados na empunhadura (a mão dela, sem mão extra).
	if show_fingers:
		for i in 3:
			var fy := 1.0 + float(i) * 4.4
			var fx := 0.5 - float(i) * 1.3 + kick
			draw_colored_polygon(PackedVector2Array([
				Vector2(fx - 7.5, fy), Vector2(fx + 1.5, fy + 0.8),
				Vector2(fx + 0.8, fy + 4.0), Vector2(fx - 8.2, fy + 3.6)]),
				SKIN if i % 2 == 0 else SKIN_DARK)
		# Polegar apoiado na lateral.
		draw_colored_polygon(PackedVector2Array([
			Vector2(-6 + kick, -3 + lift), Vector2(3 + kick, -1 + lift),
			Vector2(2 + kick, 3 + lift), Vector2(-7 + kick, 2 + lift)]),
			SKIN)
	# Muzzle flash: estrela luminosa na boca do cano.
	if flash_time > 0.0:
		var m := Vector2(47 + kick, -6 + lift)
		var s := 1.0 + randf_range(-0.15, 0.3)
		draw_circle(m, 13.0 * s, Color(1.0, 0.62, 0.15, 0.35))
		var star := PackedVector2Array()
		var spikes := [34.0, 9.0, 20.0, 8.0, 15.0, 8.0, 20.0, 9.0]
		for i in spikes.size():
			var a := TAU * float(i) / float(spikes.size())
			star.append(m + Vector2(cos(a), sin(a) * 0.62) * spikes[i] * s)
		draw_colored_polygon(star, Color(1.0, 0.78, 0.25, 0.95))
		draw_circle(m, 6.5 * s, Color(1.0, 0.95, 0.75, 1.0))
